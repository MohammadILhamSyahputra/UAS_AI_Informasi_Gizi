import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../data/models/analysis_result.dart';
import 'yolo_postprocess.dart';

abstract class YoloDetectorService {
  Future<YoloDetectionResult> detectAndCrop({
    required String imagePath,
    bool forceFullImage = false,
  });

  void dispose();
}

class _PreprocessedImage {
  const _PreprocessedImage({
    required this.inputFlat,
    required this.meta,
    required this.bakedJpegBytes,
  });

  final Float32List inputFlat;
  final LetterboxMeta meta;
  final Uint8List bakedJpegBytes;
}

class _CropOutput {
  const _CropOutput({
    required this.jpegBytes,
    required this.width,
    required this.height,
  });

  final Uint8List jpegBytes;
  final int width;
  final int height;
}

class TfliteYoloDetectorService implements YoloDetectorService {
  TfliteYoloDetectorService({
    this.modelAssetPath = 'assets/models/best_float32.tflite',
    this.inputSize = 512,
    this.confThreshold = 0.25,
    this.iouThreshold = 0.45,
  });

  final String modelAssetPath;
  final int inputSize;
  final double confThreshold;
  final double iouThreshold;

  Interpreter? _interpreter;

  Future<Interpreter> _ensureInterpreter() async {
    final existing = _interpreter;
    if (existing != null) return existing;

    final options = InterpreterOptions()..threads = 4;
    final interpreter = await Interpreter.fromAsset(
      modelAssetPath,
      options: options,
    );
    _interpreter = interpreter;
    return interpreter;
  }

  @override
  Future<YoloDetectionResult> detectAndCrop({
    required String imagePath,
    bool forceFullImage = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    final rawFileBytes = await File(imagePath).readAsBytes();

    final preprocessed = await Isolate.run(
      () => _decodeBakeAndLetterbox(rawFileBytes, inputSize),
    );

    if (forceFullImage) {
      final fullCrop = await Isolate.run(
        () => _resizeForAnalysis(preprocessed.bakedJpegBytes, maxLongSide: 1280),
      );
      stopwatch.stop();
      return YoloDetectionResult(
        detected: false,
        usedFullImageFallback: true,
        confidence: 0.0,
        detectionCount: 0,
        bbox: null,
        originalWidth: preprocessed.meta.origWidth,
        originalHeight: preprocessed.meta.origHeight,
        cropImageBytes: fullCrop.jpegBytes,
        cropWidth: fullCrop.width,
        cropHeight: fullCrop.height,
        elapsedMs: stopwatch.elapsedMilliseconds.toDouble(),
      );
    }

    final interpreter = await _ensureInterpreter();
    final inputTensor = interpreter.getInputTensor(0);
    final outputTensor = interpreter.getOutputTensor(0);
    final inputShape = inputTensor.shape; // [1, 512, 512, 3]
    final outputShape = outputTensor.shape; // [1, 5, 5376]

    final outputElements = outputShape.fold<int>(1, (a, b) => a * b);
    final outputFlat = Float32List(outputElements);

    // Pass ByteBuffers directly so TFLite copies raw float32 bytes in/out
    // of inputFlat and outputFlat without creating nested Dart List copies.
    interpreter.run(preprocessed.inputFlat.buffer, outputFlat.buffer);

    final dim1 = outputShape[1];
    final dim2 = outputShape[2];
    final output2d = List<List<double>>.generate(
      dim1,
      (r) => List<double>.generate(
        dim2,
        (c) => outputFlat[r * dim2 + c],
        growable: false,
      ),
      growable: false,
    );

    final detections = decodeYolo11Detections(
      output2d: output2d,
      meta: preprocessed.meta,
      confThreshold: confThreshold,
      iouThreshold: iouThreshold,
    );

    if (kDebugMode) {
      double maxConf = 0.0;
      if (dim1 == 5 && dim2 != 5) {
        for (var i = 0; i < dim2; i++) {
          final c = output2d[4][i];
          if (c > maxConf) maxConf = c;
        }
      } else if (dim2 == 5) {
        for (var i = 0; i < dim1; i++) {
          final c = output2d[i][4];
          if (c > maxConf) maxConf = c;
        }
      }
      debugPrint(
        '[YOLO] input=$inputShape output=$outputShape '
        'img=${preprocessed.meta.origWidth}x${preprocessed.meta.origHeight} '
        'maxConf=${maxConf.toStringAsFixed(4)} detections=${detections.length}',
      );
    }

    if (detections.isEmpty) {
      stopwatch.stop();
      return YoloDetectionResult(
        detected: false,
        usedFullImageFallback: false,
        confidence: 0.0,
        detectionCount: 0,
        bbox: null,
        originalWidth: preprocessed.meta.origWidth,
        originalHeight: preprocessed.meta.origHeight,
        cropImageBytes: Uint8List(0),
        cropWidth: 0,
        cropHeight: 0,
        elapsedMs: stopwatch.elapsedMilliseconds.toDouble(),
      );
    }

    final best = detections.first;
    final bbox = expandAndClampBbox(
      best,
      imageWidth: preprocessed.meta.origWidth,
      imageHeight: preprocessed.meta.origHeight,
      paddingRatio: 0.03,
    );

    final cropped = await Isolate.run(
      () => _cropAndEncodeJpeg(
        preprocessed.bakedJpegBytes,
        bbox.x1,
        bbox.y1,
        bbox.width,
        bbox.height,
        maxLongSide: 1280,
      ),
    );

    stopwatch.stop();
    return YoloDetectionResult(
      detected: true,
      usedFullImageFallback: false,
      confidence: best.confidence,
      detectionCount: detections.length,
      bbox: bbox,
      originalWidth: preprocessed.meta.origWidth,
      originalHeight: preprocessed.meta.origHeight,
      cropImageBytes: cropped.jpegBytes,
      cropWidth: cropped.width,
      cropHeight: cropped.height,
      elapsedMs: stopwatch.elapsedMilliseconds.toDouble(),
    );
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

_PreprocessedImage _decodeBakeAndLetterbox(Uint8List rawBytes, int inputSize) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    throw const FormatException('File gambar tidak dapat dibaca.');
  }
  final oriented = img.bakeOrientation(decoded);
  final meta = computeLetterboxMeta(
    origWidth: oriented.width,
    origHeight: oriented.height,
    inputSize: inputSize,
  );

  final resized = img.copyResize(
    oriented,
    width: meta.newWidth,
    height: meta.newHeight,
    interpolation: img.Interpolation.linear,
  );

  const double padNorm = 114.0 / 255.0;
  final inputFlat = Float32List(inputSize * inputSize * 3);
  inputFlat.fillRange(0, inputFlat.length, padNorm);

  for (var y = 0; y < meta.newHeight; y++) {
    final dstRowOffset = (y + meta.padY) * inputSize;
    for (var x = 0; x < meta.newWidth; x++) {
      final pixel = resized.getPixel(x, y);
      final base = (dstRowOffset + (x + meta.padX)) * 3;
      inputFlat[base] = pixel.r / 255.0;
      inputFlat[base + 1] = pixel.g / 255.0;
      inputFlat[base + 2] = pixel.b / 255.0;
    }
  }

  final bakedJpeg = Uint8List.fromList(img.encodeJpg(oriented, quality: 92));
  return _PreprocessedImage(
    inputFlat: inputFlat,
    meta: meta,
    bakedJpegBytes: bakedJpeg,
  );
}

_CropOutput _cropAndEncodeJpeg(
  Uint8List bakedJpeg,
  int x,
  int y,
  int width,
  int height, {
  int maxLongSide = 1280,
}) {
  final decoded = img.decodeJpg(bakedJpeg)!;
  var cropped = img.copyCrop(decoded, x: x, y: y, width: width, height: height);
  cropped = _fitMaxLongSide(cropped, maxLongSide);
  return _CropOutput(
    jpegBytes: Uint8List.fromList(img.encodeJpg(cropped, quality: 90)),
    width: cropped.width,
    height: cropped.height,
  );
}

_CropOutput _resizeForAnalysis(Uint8List bakedJpeg, {int maxLongSide = 1280}) {
  final decoded = img.decodeJpg(bakedJpeg)!;
  final fitted = _fitMaxLongSide(decoded, maxLongSide);
  return _CropOutput(
    jpegBytes: Uint8List.fromList(img.encodeJpg(fitted, quality: 90)),
    width: fitted.width,
    height: fitted.height,
  );
}

img.Image _fitMaxLongSide(img.Image source, int maxLongSide) {
  final longSide = source.width > source.height ? source.width : source.height;
  if (longSide <= maxLongSide) return source;
  final scale = maxLongSide / longSide;
  return img.copyResize(
    source,
    width: (source.width * scale).round(),
    height: (source.height * scale).round(),
    interpolation: img.Interpolation.linear,
  );
}
