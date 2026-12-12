import 'package:flutter/material.dart';

import 'app.dart';
import 'data/gateway_api_client.dart';
import 'data/server_config_store.dart';
import 'logic/analysis_controller.dart';
import 'services/ocr_service.dart';
import 'services/yolo_detector_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final controller = AnalysisController(
    yoloService: TfliteYoloDetectorService(),
    ocrService: MlKitOcrService(),
    gatewayClient: HttpGatewayApiClient(),
    configStore: SharedPrefsServerConfigStore(),
  );
  await controller.initialize();

  runApp(NutriScanApp(controller: controller));
}
