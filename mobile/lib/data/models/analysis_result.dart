import 'dart:typed_data';

class BoundingBoxPx {
  const BoundingBoxPx({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  final int x1;
  final int y1;
  final int x2;
  final int y2;

  int get width => (x2 - x1).clamp(0, 100000);
  int get height => (y2 - y1).clamp(0, 100000);
}

class YoloDetectionResult {
  const YoloDetectionResult({
    required this.detected,
    required this.usedFullImageFallback,
    required this.confidence,
    required this.detectionCount,
    required this.bbox,
    required this.originalWidth,
    required this.originalHeight,
    required this.cropImageBytes,
    required this.cropWidth,
    required this.cropHeight,
    required this.elapsedMs,
  });

  final bool detected;
  final bool usedFullImageFallback;
  final double confidence;
  final int detectionCount;
  final BoundingBoxPx? bbox;
  final int originalWidth;
  final int originalHeight;
  final Uint8List cropImageBytes;
  final int cropWidth;
  final int cropHeight;
  final double elapsedMs;
}

class OcrOutput {
  const OcrOutput({
    required this.text,
    required this.lineCount,
    required this.elapsedMs,
  });

  final String text;
  final int lineCount;
  final double elapsedMs;
}

class NutrientItem {
  const NutrientItem({
    required this.name,
    required this.amount,
    this.percentAkg,
  });

  final String name;
  final String amount;
  final String? percentAkg;

  factory NutrientItem.fromJson(Map<String, dynamic> json) {
    return NutrientItem(
      name: (json['name'] ?? '').toString(),
      amount: (json['amount'] ?? '').toString(),
      percentAkg: json['percent_akg']?.toString(),
    );
  }
}

class NutritionFacts {
  const NutritionFacts({
    this.productName,
    this.servingSize,
    this.servingsPerPackage,
    this.energy,
    this.energyFromFat,
    required this.nutrients,
  });

  final String? productName;
  final String? servingSize;
  final String? servingsPerPackage;
  final String? energy;
  final String? energyFromFat;
  final List<NutrientItem> nutrients;

  factory NutritionFacts.fromJson(Map<String, dynamic> json) {
    final rawList = json['nutrients'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(NutrientItem.fromJson)
            .toList()
        : <NutrientItem>[];

    return NutritionFacts(
      productName: json['product_name']?.toString(),
      servingSize: json['serving_size']?.toString(),
      servingsPerPackage: json['servings_per_package']?.toString(),
      energy: json['energy']?.toString(),
      energyFromFat: json['energy_from_fat']?.toString(),
      nutrients: items,
    );
  }
}

class GeminiAssessment {
  const GeminiAssessment({
    required this.score,
    required this.verdict,
    required this.verdictLabel,
    required this.summary,
    required this.recommendation,
    required this.positiveHighlights,
    required this.cautions,
    required this.nutrition,
    required this.model,
    required this.elapsedMs,
  });

  final int score;
  final String verdict;
  final String verdictLabel;
  final String summary;
  final String recommendation;
  final List<String> positiveHighlights;
  final List<String> cautions;
  final NutritionFacts nutrition;
  final String model;
  final double elapsedMs;

  factory GeminiAssessment.fromJson(Map<String, dynamic> json) {
    List<String> parseStrings(dynamic raw) {
      if (raw is! List) return const [];
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }

    final rawNutrition = json['nutrition'];
    return GeminiAssessment(
      score: (json['score'] is num) ? (json['score'] as num).round() : 0,
      verdict: (json['verdict'] ?? 'batasi_konsumsi').toString(),
      verdictLabel: (json['verdict_label'] ?? 'Batasi Konsumsi').toString(),
      summary: (json['summary'] ?? '').toString(),
      recommendation: (json['recommendation'] ?? '').toString(),
      positiveHighlights: parseStrings(json['positive_highlights']),
      cautions: parseStrings(json['cautions']),
      nutrition: rawNutrition is Map<String, dynamic>
          ? NutritionFacts.fromJson(rawNutrition)
          : const NutritionFacts(nutrients: []),
      model: (json['model'] ?? 'gemini-2.5-flash').toString(),
      elapsedMs: (json['elapsed_ms'] is num)
          ? (json['elapsed_ms'] as num).toDouble()
          : 0.0,
    );
  }
}

class GatewayHealth {
  const GatewayHealth({
    required this.status,
    required this.geminiConfigured,
    required this.geminiModel,
  });

  final String status;
  final bool geminiConfigured;
  final String geminiModel;

  factory GatewayHealth.fromJson(Map<String, dynamic> json) {
    return GatewayHealth(
      status: (json['status'] ?? 'unknown').toString(),
      geminiConfigured: json['gemini_configured'] == true,
      geminiModel: (json['gemini_model'] ?? 'gemini-2.5-flash').toString(),
    );
  }
}

class FullAnalysisResult {
  const FullAnalysisResult({
    required this.originalImagePath,
    required this.detection,
    required this.ocr,
    required this.assessment,
  });

  final String originalImagePath;
  final YoloDetectionResult detection;
  final OcrOutput ocr;
  final GeminiAssessment assessment;

  double get totalElapsedMs =>
      detection.elapsedMs + ocr.elapsedMs + assessment.elapsedMs;
}
