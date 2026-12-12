import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/gateway_api_client.dart';
import 'package:mobile/data/models/analysis_result.dart';
import 'package:mobile/data/server_config_store.dart';
import 'package:mobile/logic/analysis_controller.dart';
import 'package:mobile/services/ocr_service.dart';
import 'package:mobile/services/yolo_detector_service.dart';

class _FakeYoloService implements YoloDetectorService {
  _FakeYoloService({this.shouldDetect = true});

  bool shouldDetect;
  bool lastForceFull = false;

  @override
  Future<YoloDetectionResult> detectAndCrop({
    required String imagePath,
    bool forceFullImage = false,
  }) async {
    lastForceFull = forceFullImage;
    if (!shouldDetect && !forceFullImage) {
      return YoloDetectionResult(
        detected: false,
        usedFullImageFallback: false,
        confidence: 0,
        detectionCount: 0,
        bbox: null,
        originalWidth: 1000,
        originalHeight: 1000,
        cropImageBytes: Uint8List(0),
        cropWidth: 0,
        cropHeight: 0,
        elapsedMs: 42,
      );
    }
    return YoloDetectionResult(
      detected: !forceFullImage,
      usedFullImageFallback: forceFullImage,
      confidence: forceFullImage ? 0.0 : 0.88,
      detectionCount: forceFullImage ? 0 : 1,
      bbox: forceFullImage
          ? null
          : const BoundingBoxPx(x1: 100, y1: 100, x2: 500, y2: 700),
      originalWidth: 1000,
      originalHeight: 1000,
      cropImageBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
      cropWidth: 400,
      cropHeight: 600,
      elapsedMs: 55,
    );
  }

  @override
  void dispose() {}
}

class _FakeOcrService implements OcrService {
  _FakeOcrService({this.text = 'INFORMASI NILAI GIZI\nGula | 10 g'});

  String text;

  @override
  Future<OcrOutput> recognizeText(Uint8List imageBytes) async {
    return OcrOutput(
      text: text,
      lineCount: text.isEmpty ? 0 : text.split('\n').length,
      elapsedMs: 80,
    );
  }

  @override
  Future<void> dispose() async {}
}

class _FakeGatewayClient implements GatewayApiClient {
  _FakeGatewayClient({
    this.configured = true,
    this.throwError,
  });

  bool configured;
  GatewayException? throwError;

  @override
  Future<GatewayHealth> checkHealth(String baseUrl) async {
    return GatewayHealth(
      status: 'ok',
      geminiConfigured: configured,
      geminiModel: 'gemini-2.5-flash',
    );
  }

  @override
  Future<GeminiAssessment> analyzeNutrition({
    required String baseUrl,
    required String ocrText,
    Uint8List? cropImageBytes,
  }) async {
    if (throwError != null) throw throwError!;
    return const GeminiAssessment(
      score: 76,
      verdict: 'baik_dikonsumsi',
      verdictLabel: 'Baik Dikonsumsi',
      summary: 'Kandungan gizi cukup seimbang.',
      recommendation: 'Dapat dikonsumsi sebagai bagian dari pola makan harian.',
      positiveHighlights: ['Protein 6 g'],
      cautions: ['Gula 10 g'],
      nutrition: NutritionFacts(
        servingSize: '200 ml',
        energy: '120 kkal',
        nutrients: [
          NutrientItem(name: 'Gula', amount: '10 g', percentAkg: null),
        ],
      ),
      model: 'gemini-2.5-flash',
      elapsedMs: 410,
    );
  }
}

class _InMemoryConfigStore implements ServerConfigStore {
  String _url = 'http://10.0.2.2:8000';

  @override
  Future<String> loadServerUrl() async => _url;

  @override
  Future<void> saveServerUrl(String url) async => _url = url;
}

void main() {
  test('full pipeline succeeds from YOLO -> OCR -> Gemini Gateway', () async {
    final controller = AnalysisController(
      yoloService: _FakeYoloService(),
      ocrService: _FakeOcrService(),
      gatewayClient: _FakeGatewayClient(),
      configStore: _InMemoryConfigStore(),
    );

    await controller.initialize();
    expect(controller.connectionStatus, ConnectionStatus.connected);

    controller.setSelectedImage('/tmp/sample.jpg');
    final result = await controller.analyze();

    expect(result, isNotNull);
    expect(result!.assessment.score, 76);
    expect(result.assessment.verdict, 'baik_dikonsumsi');
    expect(controller.failure, isNull);
    expect(
      controller.stages.every((s) => s.status == PipelineStageStatus.done),
      isTrue,
    );
    controller.dispose();
  });

  test('no YOLO detection exposes full-image fallback and succeeds on retry',
      () async {
    final yolo = _FakeYoloService(shouldDetect: false);
    final controller = AnalysisController(
      yoloService: yolo,
      ocrService: _FakeOcrService(),
      gatewayClient: _FakeGatewayClient(),
      configStore: _InMemoryConfigStore(),
    );

    controller.setSelectedImage('/tmp/sample.jpg');
    final first = await controller.analyze();
    expect(first, isNull);
    expect(controller.failure?.code, 'no_nutrition_label_detected');
    expect(controller.failure?.allowFullImageFallback, isTrue);

    final fallback = await controller.analyze(forceFullImage: true);
    expect(fallback, isNotNull);
    expect(yolo.lastForceFull, isTrue);
    expect(fallback!.detection.usedFullImageFallback, isTrue);
    controller.dispose();
  });

  test('empty OCR result produces ocr_no_text failure', () async {
    final controller = AnalysisController(
      yoloService: _FakeYoloService(),
      ocrService: _FakeOcrService(text: '   '),
      gatewayClient: _FakeGatewayClient(),
      configStore: _InMemoryConfigStore(),
    );

    controller.setSelectedImage('/tmp/sample.jpg');
    final res = await controller.analyze();
    expect(res, isNull);
    expect(controller.failure?.code, 'ocr_no_text');
    controller.dispose();
  });

  test('gateway 503 api key missing surfaces clear failure', () async {
    final controller = AnalysisController(
      yoloService: _FakeYoloService(),
      ocrService: _FakeOcrService(),
      gatewayClient: _FakeGatewayClient(
        configured: false,
        throwError: const GatewayException(
          code: 'gemini_not_configured',
          message: 'GEMINI_API_KEY belum dikonfigurasi.',
          statusCode: 503,
        ),
      ),
      configStore: _InMemoryConfigStore(),
    );

    await controller.initialize();
    expect(controller.connectionStatus, ConnectionStatus.apiKeyMissing);

    controller.setSelectedImage('/tmp/sample.jpg');
    final res = await controller.analyze();
    expect(res, isNull);
    expect(controller.failure?.code, 'gemini_not_configured');
    controller.dispose();
  });
}
