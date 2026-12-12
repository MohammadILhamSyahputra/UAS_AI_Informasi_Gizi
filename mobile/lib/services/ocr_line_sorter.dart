import 'dart:math' as math;

class OcrBoxLine {
  const OcrBoxLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2.0;
  double get centerX => (left + right) / 2.0;
  double get height => math.max(1.0, bottom - top);
}

/// Groups OCR lines into table rows (top-to-bottom, left-to-right) separated by ` | `.
String formatOcrLinesAsTable(List<OcrBoxLine> rawLines) {
  final filtered = rawLines
      .where((line) => line.text.trim().isNotEmpty)
      .toList();
  if (filtered.isEmpty) return '';

  final heights = filtered.map((l) => l.height).toList()..sort();
  final medianHeight = heights[heights.length ~/ 2];
  final rowThreshold = math.max(6.0, medianHeight * 0.55);

  filtered.sort((a, b) => a.centerY.compareTo(b.centerY));

  final rows = <List<OcrBoxLine>>[];
  final rowCenterYs = <double>[];

  for (final line in filtered) {
    if (rows.isEmpty || (line.centerY - rowCenterYs.last).abs() > rowThreshold) {
      rows.add([line]);
      rowCenterYs.add(line.centerY);
    } else {
      final currentRow = rows.last;
      currentRow.add(line);
      final avgY = currentRow.fold<double>(0.0, (sum, item) => sum + item.centerY) /
          currentRow.length;
      rowCenterYs[rowCenterYs.length - 1] = avgY;
    }
  }

  final buffer = StringBuffer();
  for (var i = 0; i < rows.length; i++) {
    final row = rows[i]..sort((a, b) => a.left.compareTo(b.left));
    final joined = row.map((item) => item.text.trim()).join(' | ');
    if (i > 0) buffer.writeln();
    buffer.write(joined);
  }
  return buffer.toString();
}
