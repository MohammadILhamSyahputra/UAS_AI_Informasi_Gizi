import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app.dart';
import 'package:mobile/data/gateway_api_client.dart';
import 'package:mobile/data/models/analysis_result.dart';
import 'package:mobile/data/server_config_store.dart';
import 'package:mobile/logic/analysis_controller.dart';
import 'package:mobile/services/ocr_service.dart';
import 'package:mobile/services/yolo_detector_service.dart';

class _StubYolo implements YoloDetectorService {
  @override
  Future<YoloDetectionResult> detectAndCrop({
    required String imagePath,
    bool forceFullImage = false,
  }) async {
    throw UnimplementedError();
  }

  @override
  void dispose() {}
}

class _StubOcr implements OcrService {
  @override
  Future<OcrOutput> recognizeText(Uint8List imageBytes) async {
    throw UnimplementedError();
  }

  @override
  Future<void> dispose() async {}
}

class _StubGateway implements GatewayApiClient {
  @override
  Future<GatewayHealth> checkHealth(String baseUrl) async {
    return const GatewayHealth(
      status: 'ok',
      geminiConfigured: true,
      geminiModel: 'gemini-2.5-flash',
    );
  }

  @override
  Future<GeminiAssessment> analyzeNutrition({
    required String baseUrl,
    required String ocrText,
    Uint8List? cropImageBytes,
  }) async {
    throw UnimplementedError();
  }
}

class _StubStore implements ServerConfigStore {
  @override
  Future<String> loadServerUrl() async => 'http://10.0.2.2:8000';

  @override
  Future<void> saveServerUrl(String url) async {}
}

void main() {
  testWidgets('NutriScan home screen renders core controls in Indonesian',
      (WidgetTester tester) async {
    final controller = AnalysisController(
      yoloService: _StubYolo(),
      ocrService: _StubOcr(),
      gatewayClient: _StubGateway(),
      configStore: _StubStore(),
    );
    await controller.initialize();

    await tester.pumpWidget(NutriScanApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('NutriScan'), findsOneWidget);
    expect(find.text('Gateway Aktif'), findsOneWidget);
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Analisa Nilai Gizi'), findsOneWidget);

    controller.dispose();
  });
}
