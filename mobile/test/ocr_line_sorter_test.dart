import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/ocr_line_sorter.dart';

void main() {
  test('groups nutrition table cells into ordered rows separated by pipe', () {
    final lines = [
      const OcrBoxLine(text: '4%', left: 260, top: 82, right: 300, bottom: 102),
      const OcrBoxLine(text: 'INFORMASI NILAI GIZI', left: 20, top: 10, right: 280, bottom: 35),
      const OcrBoxLine(text: '11 g', left: 170, top: 80, right: 220, bottom: 100),
      const OcrBoxLine(text: 'Gula', left: 20, top: 81, right: 80, bottom: 101),
      const OcrBoxLine(text: '55 mg', left: 170, top: 120, right: 230, bottom: 140),
      const OcrBoxLine(text: 'Natrium', left: 20, top: 121, right: 100, bottom: 141),
    ];

    final formatted = formatOcrLinesAsTable(lines);
    expect(
      formatted,
      'INFORMASI NILAI GIZI\n'
      'Gula | 11 g | 4%\n'
      'Natrium | 55 mg',
    );
  });

  test('returns empty string for empty or blank input', () {
    expect(formatOcrLinesAsTable(const []), '');
    expect(
      formatOcrLinesAsTable(const [
        OcrBoxLine(text: '   ', left: 0, top: 0, right: 10, bottom: 10),
      ]),
      '',
    );
  });
}
