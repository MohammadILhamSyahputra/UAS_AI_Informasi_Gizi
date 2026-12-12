import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'logic/analysis_controller.dart';
import 'screens/home_screen.dart';

class NutriScanApp extends StatelessWidget {
  const NutriScanApp({
    super.key,
    required this.controller,
  });

  final AnalysisController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriScan - Analisa Nilai Gizi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeScreen(controller: controller),
    );
  }
}
