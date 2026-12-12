import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/yolo_postprocess.dart';

void main() {
  group('computeLetterboxMeta', () {
    test('preserves aspect ratio for portrait image 1204x1600 -> 512', () {
      final meta = computeLetterboxMeta(
        origWidth: 1204,
        origHeight: 1600,
        inputSize: 512,
      );
      expect(meta.scale, closeTo(512 / 1600, 1e-6));
      expect(meta.newHeight, 512);
      expect(meta.newWidth, 385);
      expect(meta.padY, 0);
      expect(meta.padX, (512 - 385) ~/ 2);
    });
  });

  group('decodeYolo11Detections', () {
    test('decodes channel-first [5, N] pixel-scaled coordinates matching susu.jpeg', () {
      final meta = computeLetterboxMeta(
        origWidth: 1204,
        origHeight: 1600,
        inputSize: 512,
      );
      // Matches actual TFLite output on susu.jpeg:
      // raw=(246.505, 241.759, 104.370, 168.892), conf=0.8508
      final output2d = <List<double>>[
        [246.505, 247.0, 100.0], // cx
        [241.759, 242.0, 100.0], // cy
        [104.370, 105.0, 40.0], // w
        [168.892, 169.0, 40.0], // h
        [0.8508, 0.72, 0.10], // conf (second overlaps -> NMS suppresses, third below threshold)
      ];

      final detections = decodeYolo11Detections(
        output2d: output2d,
        meta: meta,
        confThreshold: 0.25,
      );

      expect(detections.length, 1);
      final best = detections.first;
      expect(best.confidence, closeTo(0.8508, 1e-4));
      expect(best.x1, closeTo(410.4, 3.0));
      expect(best.y1, closeTo(491.6, 3.0));
      expect(best.x2, closeTo(736.5, 3.0));
      expect(best.y2, closeTo(1019.4, 3.0));
    });

    test('decodes channel-first [5, N] coordinates matching abon.jpg', () {
      final meta = computeLetterboxMeta(
        origWidth: 3072,
        origHeight: 4080,
        inputSize: 512,
      );
      // Matches actual TFLite output on abon.jpg:
      // raw=(203.704, 286.748, 186.612, 218.628), conf=0.8810
      final output2d = <List<double>>[
        [203.704],
        [286.748],
        [186.612],
        [218.628],
        [0.8810],
      ];

      final detections = decodeYolo11Detections(
        output2d: output2d,
        meta: meta,
        confThreshold: 0.25,
      );

      expect(detections.length, 1);
      final best = detections.first;
      expect(best.confidence, closeTo(0.8810, 1e-4));
      expect(best.x1, closeTo(377.7, 10.0));
      expect(best.y1, closeTo(1413.9, 10.0));
      expect(best.x2, closeTo(1864.8, 10.0));
      expect(best.y2, closeTo(3156.1, 10.0));
    });

    test('decodes normalized [0..1] coordinates automatically', () {
      final meta = computeLetterboxMeta(
        origWidth: 1000,
        origHeight: 1000,
        inputSize: 512,
      );
      final output2d = <List<double>>[
        [0.5],
        [0.5],
        [0.4],
        [0.6],
        [0.9],
      ];

      final detections = decodeYolo11Detections(output2d: output2d, meta: meta);
      expect(detections.length, 1);
      expect(detections.first.x1, closeTo(300.0, 2.0));
      expect(detections.first.y1, closeTo(200.0, 2.0));
      expect(detections.first.x2, closeTo(700.0, 2.0));
      expect(detections.first.y2, closeTo(800.0, 2.0));
    });
  });

  group('expandAndClampBbox', () {
    test('adds 3% longest-side padding and clamps to image bounds', () {
      const det = RawDetection(
        x1: 2,
        y1: 50,
        x2: 202,
        y2: 250,
        confidence: 0.85,
      );
      final bbox = expandAndClampBbox(
        det,
        imageWidth: 205,
        imageHeight: 300,
        paddingRatio: 0.03,
      );
      expect(bbox.x1, 0);
      expect(bbox.y1, 44);
      expect(bbox.x2, 205);
      expect(bbox.y2, 256);
    });
  });
}
