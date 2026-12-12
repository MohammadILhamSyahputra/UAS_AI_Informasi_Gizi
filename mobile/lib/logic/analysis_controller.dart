import 'package:flutter/foundation.dart';

import '../core/server_url.dart';
import '../data/gateway_api_client.dart';
import '../data/models/analysis_result.dart';
import '../data/server_config_store.dart';
import '../services/ocr_service.dart';
import '../services/yolo_detector_service.dart';

enum ConnectionStatus { checking, connected, apiKeyMissing, offline }

enum PipelineStageStatus { pending, running, done, failed }

class PipelineStageItem {
  const PipelineStageItem({
    required this.key,
    required this.label,
    required this.status,
    this.detail,
    this.elapsedMs,
  });

  final String key;
  final String label;
  final PipelineStageStatus status;
  final String? detail;
  final double? elapsedMs;

  PipelineStageItem copyWith({
    PipelineStageStatus? status,
    String? detail,
    double? elapsedMs,
  }) {
    return PipelineStageItem(
      key: key,
      label: label,
      status: status ?? this.status,
      detail: detail ?? this.detail,
      elapsedMs: elapsedMs ?? this.elapsedMs,
    );
  }
}

class AnalysisFailure {
  const AnalysisFailure({
    required this.code,
    required this.title,
    required this.message,
    this.allowFullImageFallback = false,
  });

  final String code;
  final String title;
  final String message;
  final bool allowFullImageFallback;
}

class AnalysisController extends ChangeNotifier {
  AnalysisController({
    required this._yoloService,
    required this._ocrService,
    required this._gatewayClient,
    required this._configStore,
  });

  final YoloDetectorService _yoloService;
  final OcrService _ocrService;
  final GatewayApiClient _gatewayClient;
  final ServerConfigStore _configStore;

  String _serverUrl = kDefaultEmulatorServerUrl;
  ConnectionStatus _connectionStatus = ConnectionStatus.checking;
  String? _connectionMessage;
  String? _geminiModel;

  String? _selectedImagePath;
  bool _isAnalyzing = false;
  List<PipelineStageItem> _stages = _initialStages();
  FullAnalysisResult? _lastResult;
  AnalysisFailure? _failure;

  String get serverUrl => _serverUrl;
  ConnectionStatus get connectionStatus => _connectionStatus;
  String? get connectionMessage => _connectionMessage;
  String? get geminiModel => _geminiModel;

  String? get selectedImagePath => _selectedImagePath;
  bool get isAnalyzing => _isAnalyzing;
  List<PipelineStageItem> get stages => List.unmodifiable(_stages);
  FullAnalysisResult? get lastResult => _lastResult;
  AnalysisFailure? get failure => _failure;

  static List<PipelineStageItem> _initialStages() => const [
        PipelineStageItem(
          key: 'yolo',
          label: 'Deteksi tabel gizi (YOLO On-Device)',
          status: PipelineStageStatus.pending,
        ),
        PipelineStageItem(
          key: 'ocr',
          label: 'Baca teks & angka (ML Kit OCR)',
          status: PipelineStageStatus.pending,
        ),
        PipelineStageItem(
          key: 'gemini',
          label: 'Analisa kelayakan konsumsi (Gemini Gateway)',
          status: PipelineStageStatus.pending,
        ),
      ];

  Future<void> initialize() async {
    _serverUrl = await _configStore.loadServerUrl();
    notifyListeners();
    await checkConnection();
  }

  Future<bool> checkConnection({String? overrideUrl}) async {
    final target = overrideUrl ?? _serverUrl;
    _connectionStatus = ConnectionStatus.checking;
    _connectionMessage = 'Memeriksa server Gateway...';
    notifyListeners();

    try {
      final health = await _gatewayClient.checkHealth(target);
      _geminiModel = health.geminiModel;
      if (health.geminiConfigured) {
        _connectionStatus = ConnectionStatus.connected;
        _connectionMessage = 'Terhubung (${health.geminiModel})';
      } else {
        _connectionStatus = ConnectionStatus.apiKeyMissing;
        _connectionMessage = 'Server aktif, tapi GEMINI_API_KEY belum diisi';
      }
      notifyListeners();
      return true;
    } on GatewayException catch (e) {
      _connectionStatus = ConnectionStatus.offline;
      _connectionMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _connectionStatus = ConnectionStatus.offline;
      _connectionMessage = 'Tidak dapat terhubung ke server Gateway.';
      notifyListeners();
      return false;
    }
  }

  Future<void> updateServerUrl(String normalizedUrl) async {
    _serverUrl = normalizedUrl;
    await _configStore.saveServerUrl(normalizedUrl);
    notifyListeners();
    await checkConnection();
  }

  void setSelectedImage(String path) {
    _selectedImagePath = path;
    _failure = null;
    _lastResult = null;
    _stages = _initialStages();
    notifyListeners();
  }

  void clearSelection() {
    _selectedImagePath = null;
    _failure = null;
    _lastResult = null;
    _stages = _initialStages();
    notifyListeners();
  }

  void _updateStage(
    int index, {
    required PipelineStageStatus status,
    String? detail,
    double? elapsedMs,
  }) {
    final next = List<PipelineStageItem>.from(_stages);
    next[index] = next[index].copyWith(
      status: status,
      detail: detail,
      elapsedMs: elapsedMs,
    );
    _stages = next;
    notifyListeners();
  }

  /// Runs YOLO On-Device -> ML Kit OCR On-Device -> Gemini Gateway.
  /// Returns the completed [FullAnalysisResult] on success, or `null` on failure.
  Future<FullAnalysisResult?> analyze({bool forceFullImage = false}) async {
    final imagePath = _selectedImagePath;
    if (imagePath == null || _isAnalyzing) return null;

    _isAnalyzing = true;
    _failure = null;
    _lastResult = null;
    _stages = _initialStages();
    notifyListeners();

    try {
      // Stage 1: On-Device YOLO11 TFLite
      _updateStage(0, status: PipelineStageStatus.running);
      final detection = await _yoloService.detectAndCrop(
        imagePath: imagePath,
        forceFullImage: forceFullImage,
      );

      if (!detection.detected && !forceFullImage) {
        _updateStage(
          0,
          status: PipelineStageStatus.failed,
          detail: 'Tabel nilai gizi tidak terdeteksi',
          elapsedMs: detection.elapsedMs,
        );
        _failure = const AnalysisFailure(
          code: 'no_nutrition_label_detected',
          title: 'Tabel Nilai Gizi Tidak Terdeteksi',
          message:
              'Model YOLO tidak menemukan tabel Informasi Nilai Gizi pada foto ini. '
              'Pastikan tabel terlihat jelas dan tegak, atau coba analisa menggunakan gambar penuh.',
          allowFullImageFallback: true,
        );
        return null;
      }

      _updateStage(
        0,
        status: PipelineStageStatus.done,
        detail: forceFullImage
            ? 'Mode gambar penuh'
            : 'Confidence ${(detection.confidence * 100).toStringAsFixed(1)}%',
        elapsedMs: detection.elapsedMs,
      );

      // Stage 2: On-Device Google ML Kit OCR
      _updateStage(1, status: PipelineStageStatus.running);
      final ocr = await _ocrService.recognizeText(detection.cropImageBytes);
      if (ocr.text.trim().isEmpty) {
        _updateStage(
          1,
          status: PipelineStageStatus.failed,
          detail: 'Teks tidak terbaca',
          elapsedMs: ocr.elapsedMs,
        );
        _failure = const AnalysisFailure(
          code: 'ocr_no_text',
          title: 'Teks Tidak Terbaca',
          message:
              'OCR tidak menemukan tulisan/angka pada potongan gambar. '
              'Coba ambil foto lebih dekat dengan pencahayaan yang cukup.',
        );
        return null;
      }

      _updateStage(
        1,
        status: PipelineStageStatus.done,
        detail: '${ocr.lineCount} baris teks terbaca',
        elapsedMs: ocr.elapsedMs,
      );

      // Stage 3: Backend FastAPI Gemini Gateway
      _updateStage(2, status: PipelineStageStatus.running);
      final assessment = await _gatewayClient.analyzeNutrition(
        baseUrl: _serverUrl,
        ocrText: ocr.text,
        cropImageBytes: detection.cropImageBytes,
      );

      _updateStage(
        2,
        status: PipelineStageStatus.done,
        detail: 'Skor ${assessment.score}/100 • ${assessment.verdictLabel}',
        elapsedMs: assessment.elapsedMs,
      );

      final result = FullAnalysisResult(
        originalImagePath: imagePath,
        detection: detection,
        ocr: ocr,
        assessment: assessment,
      );
      _lastResult = result;
      return result;
    } on GatewayException catch (e) {
      _markRunningStageFailed(e.message);
      _failure = AnalysisFailure(
        code: e.code,
        title: _titleForGatewayError(e.code),
        message: e.message,
      );
      return null;
    } catch (e) {
      _markRunningStageFailed('Terjadi kesalahan');
      _failure = AnalysisFailure(
        code: 'unexpected_error',
        title: 'Analisa Gagal',
        message: 'Terjadi kesalahan saat memproses foto: $e',
      );
      return null;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void _markRunningStageFailed(String detail) {
    final runningIdx =
        _stages.indexWhere((s) => s.status == PipelineStageStatus.running);
    if (runningIdx != -1) {
      _updateStage(
        runningIdx,
        status: PipelineStageStatus.failed,
        detail: detail,
      );
    }
  }

  String _titleForGatewayError(String code) {
    switch (code) {
      case 'gemini_not_configured':
        return 'API Key Gemini Belum Diisi';
      case 'nutrition_label_not_found':
        return 'Bukan Label Informasi Nilai Gizi';
      case 'unreachable':
      case 'network_error':
      case 'timeout':
        return 'Koneksi ke Server Gateway Gagal';
      default:
        return 'Gagal Menganalisa dengan Gemini';
    }
  }

  @override
  void dispose() {
    _yoloService.dispose();
    _ocrService.dispose();
    super.dispose();
  }
}
