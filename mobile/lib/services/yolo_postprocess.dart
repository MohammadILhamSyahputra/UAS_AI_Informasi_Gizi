import 'dart:math' as math;

import '../data/models/analysis_result.dart';

class LetterboxMeta {
  const LetterboxMeta({
    required this.origWidth,
    required this.origHeight,
    required this.inputSize,
    required this.scale,
    required this.newWidth,
    required this.newHeight,
    required this.padX,
    required this.padY,
  });

  final int origWidth;
  final int origHeight;
  final int inputSize;
  final double scale;
  final int newWidth;
  final int newHeight;
  final int padX;
  final int padY;
}

class RawDetection {
  const RawDetection({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.confidence,
  });

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double confidence;
}

LetterboxMeta computeLetterboxMeta({
  required int origWidth,
  required int origHeight,
  required int inputSize,
}) {
  final scale = math.min(inputSize / origWidth, inputSize / origHeight);
  final newWidth = (origWidth * scale).round().clamp(1, inputSize);
  final newHeight = (origHeight * scale).round().clamp(1, inputSize);
  final padX = (inputSize - newWidth) ~/ 2;
  final padY = (inputSize - newHeight) ~/ 2;

  return LetterboxMeta(
    origWidth: origWidth,
    origHeight: origHeight,
    inputSize: inputSize,
    scale: scale,
    newWidth: newWidth,
    newHeight: newHeight,
    padX: padX,
    padY: padY,
  );
}

/// Decodes YOLO11 single-class TFLite output tensor into original-image detections.
///
/// Supports both channel-first `[5, N]` and row-first `[N, 5]` 2D layouts,
/// and automatically handles normalized `[0..1]` vs pixel `[0..inputSize]` coords.
List<RawDetection> decodeYolo11Detections({
  required List<List<double>> output2d,
  required LetterboxMeta meta,
  double confThreshold = 0.25,
  double iouThreshold = 0.45,
}) {
  if (output2d.isEmpty || output2d.first.isEmpty) return const [];

  final rows = output2d.length;
  final cols = output2d.first.length;
  final channelFirst = rows == 5 && cols != 5;
  final numAnchors = channelFirst ? cols : rows;

  double read(int anchorIdx, int attrIdx) {
    return channelFirst
        ? output2d[attrIdx][anchorIdx]
        : output2d[anchorIdx][attrIdx];
  }

  final candidates = <RawDetection>[];
  double maxCoordObserved = 0.0;
  final rawBoxes = <(double cx, double cy, double w, double h, double conf)>[];

  for (var i = 0; i < numAnchors; i++) {
    final conf = read(i, 4);
    if (conf < confThreshold) continue;
    final cx = read(i, 0);
    final cy = read(i, 1);
    final w = read(i, 2);
    final h = read(i, 3);
    if (w <= 0 || h <= 0) continue;

    maxCoordObserved = math.max(
      maxCoordObserved,
      math.max(math.max(cx.abs(), cy.abs()), math.max(w.abs(), h.abs())),
    );
    rawBoxes.add((cx, cy, w, h, conf));
  }

  if (rawBoxes.isEmpty) return const [];

  final isNormalized = maxCoordObserved <= 2.0;
  final coordMul = isNormalized ? meta.inputSize.toDouble() : 1.0;

  for (final box in rawBoxes) {
    final cxPx = box.$1 * coordMul;
    final cyPx = box.$2 * coordMul;
    final wPx = box.$3 * coordMul;
    final hPx = box.$4 * coordMul;

    final x1 = ((cxPx - wPx / 2.0) - meta.padX) / meta.scale;
    final y1 = ((cyPx - hPx / 2.0) - meta.padY) / meta.scale;
    final x2 = ((cxPx + wPx / 2.0) - meta.padX) / meta.scale;
    final y2 = ((cyPx + hPx / 2.0) - meta.padY) / meta.scale;

    final clampedX1 = x1.clamp(0.0, meta.origWidth.toDouble());
    final clampedY1 = y1.clamp(0.0, meta.origHeight.toDouble());
    final clampedX2 = x2.clamp(0.0, meta.origWidth.toDouble());
    final clampedY2 = y2.clamp(0.0, meta.origHeight.toDouble());

    if (clampedX2 - clampedX1 < 4 || clampedY2 - clampedY1 < 4) continue;

    candidates.add(
      RawDetection(
        x1: clampedX1,
        y1: clampedY1,
        x2: clampedX2,
        y2: clampedY2,
        confidence: box.$5,
      ),
    );
  }

  return nonMaxSuppression(candidates, iouThreshold: iouThreshold);
}

List<RawDetection> nonMaxSuppression(
  List<RawDetection> boxes, {
  double iouThreshold = 0.45,
}) {
  if (boxes.length <= 1) return boxes;
  final sorted = List<RawDetection>.from(boxes)
    ..sort((a, b) => b.confidence.compareTo(a.confidence));

  final kept = <RawDetection>[];
  for (final candidate in sorted) {
    var suppressed = false;
    for (final selected in kept) {
      if (_iou(candidate, selected) > iouThreshold) {
        suppressed = true;
        break;
      }
    }
    if (!suppressed) kept.add(candidate);
  }
  return kept;
}

double _iou(RawDetection a, RawDetection b) {
  final interX1 = math.max(a.x1, b.x1);
  final interY1 = math.max(a.y1, b.y1);
  final interX2 = math.min(a.x2, b.x2);
  final interY2 = math.min(a.y2, b.y2);

  final interW = math.max(0.0, interX2 - interX1);
  final interH = math.max(0.0, interY2 - interY1);
  final interArea = interW * interH;
  if (interArea <= 0) return 0.0;

  final areaA = math.max(0.0, a.x2 - a.x1) * math.max(0.0, a.y2 - a.y1);
  final areaB = math.max(0.0, b.x2 - b.x1) * math.max(0.0, b.y2 - b.y1);
  final union = areaA + areaB - interArea;
  return union <= 0 ? 0.0 : interArea / union;
}

/// Expands a bounding box by [paddingRatio] of its longest side and clamps to image bounds.
BoundingBoxPx expandAndClampBbox(
  RawDetection box, {
  required int imageWidth,
  required int imageHeight,
  double paddingRatio = 0.03,
}) {
  final longest = math.max(box.x2 - box.x1, box.y2 - box.y1);
  final pad = longest * paddingRatio;

  final x1 = (box.x1 - pad).floor().clamp(0, imageWidth - 1);
  final y1 = (box.y1 - pad).floor().clamp(0, imageHeight - 1);
  final x2 = (box.x2 + pad).ceil().clamp(x1 + 1, imageWidth);
  final y2 = (box.y2 + pad).ceil().clamp(y1 + 1, imageHeight);

  return BoundingBoxPx(x1: x1, y1: y1, x2: x2, y2: y2);
}
