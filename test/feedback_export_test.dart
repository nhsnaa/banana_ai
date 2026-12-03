import 'package:banana_ai/src/services/feedback_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

// The CSV that leaves the phone is study data, so its shape is pinned here:
// column order, quoting rules and the derived average.
void main() {
  test('csv keeps a stable header and derives the average rating', () {
    final csv = FeedbackExportService.buildCsv([
      {
        'user_id': 3,
        'user_name': 'Aina',
        'ease_of_use': 4,
        'accuracy': 5,
        'usefulness': 4,
        'satisfaction': 5,
        'comment': null,
        'submitted_at': '2026-12-01T12:00:00.000',
      },
    ]);

    final lines = csv.trim().split('\n');
    expect(lines.first, FeedbackExportService.csvHeader.join(','));
    expect(lines.length, 2);
    expect(lines[1], '3,Aina,4,5,4,5,4.50,,2026-12-01T12:00:00.000');
  });

  test('csv quotes comments containing commas, quotes or newlines', () {
    final csv = FeedbackExportService.buildCsv([
      {
        'user_id': 1,
        'user_name': 'Siti',
        'ease_of_use': 3,
        'accuracy': 3,
        'usefulness': 3,
        'satisfaction': 3,
        'comment': 'Cepat, tepat. Tapi "Gemini" tak keluar.\nSaya guna di kebun.',
        'submitted_at': '2026-12-01T13:00:00.000',
      },
    ]);

    expect(csv, contains('"Cepat, tepat. Tapi ""Gemini"" tak keluar.'));
    // The quoted field keeps its embedded newline: one header line, one record
    // that spans two physical lines, plus the trailing newline = 4 segments.
    expect(csv.split('\n').length, 4);
  });

  test('csv still writes a row when ratings are missing', () {
    final csv = FeedbackExportService.buildCsv([
      {
        'user_id': 2,
        'user_name': 'Test',
        'ease_of_use': null,
        'accuracy': null,
        'usefulness': null,
        'satisfaction': null,
        'comment': '',
        'submitted_at': '2026-12-01T14:00:00.000',
      },
    ]);

    final row = csv.trim().split('\n').last;
    expect(row, '2,Test,,,,,,,2026-12-01T14:00:00.000');
  });

  test('empty export is the header only', () {
    expect(FeedbackExportService.buildCsv([]), '${FeedbackExportService.csvHeader.join(',')}\n');
  });
}
