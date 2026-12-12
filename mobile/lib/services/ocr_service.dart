import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models/analysis_result.dart';
import 'ocr_line_sorter.dart';

abstract class OcrService {
  Future<OcrOutput> recognizeText(Uint8List imageBytes);
  Future<void> dispose();
}

class MlKitOcrService implements OcrService {
  MlKitOcrService()
      : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<OcrOutput> recognizeText(Uint8List imageBytes) async {
    final stopwatch = Stopwatch()..start();
    final tempDir = await getTemporaryDirectory();
    final tempFile = File(
      '${tempDir.path}/nutriscan_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );

    try {
      await tempFile.writeAsBytes(imageBytes, flush: true);
      final inputImage = InputImage.fromFilePath(tempFile.path);
      final recognized = await _recognizer.processImage(inputImage);

      final boxLines = <OcrBoxLine>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final rect = line.boundingBox;
          final text = line.text.trim();
          if (text.isEmpty) continue;
          boxLines.add(
            OcrBoxLine(
              text: text,
              left: rect.left,
              top: rect.top,
              right: rect.right,
              bottom: rect.bottom,
            ),
          );
        }
      }

      final formatted = formatOcrLinesAsTable(boxLines);
      stopwatch.stop();
      return OcrOutput(
        text: formatted,
        lineCount: boxLines.length,
        elapsedMs: stopwatch.elapsedMilliseconds.toDouble(),
      );
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }

  @override
  Future<void> dispose() async {
    await _recognizer.close();
  }
}
