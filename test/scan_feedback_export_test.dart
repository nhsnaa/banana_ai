import 'package:banana_ai/src/services/scan_feedback_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

// The CSV is what Chapter 4 will quote, so its shape and its summary must be
// predictable without a phone: header order is stable, commas/quotes survive,
// and "not sure" is never counted as a confirmation.
void main() {
  Map<String, Object?> row({
    Object? scanId = 1,
    String status = 'correct',
    String? corrected,
    String name = 'Aina',
  }) {
    return {
      'scan_id': scanId,
      'user_id': 3,
      'user_name': name,
      'predicted_variety': 'Pisang Mas',
      'model_score': 88,
      'source': 'Camera',
      'feedback_status': status,
      'corrected_label': corrected,
      'gemini_status': 'ok',
      'scanned_at': '2026-12-01T09:14:00Z',
    };
  }

  test('writes the stable header even with no rows', () {
    expect(
      ScanFeedbackExportService.buildCsv([]).trim(),
      'scan_id,user_id,user_name,predicted_variety,model_score,source,'
      'feedback_status,corrected_label,gemini_status,scanned_at',
    );
  });

  test('keeps column order and leaves empty labels blank', () {
    final csv = ScanFeedbackExportService.buildCsv([row()]);
    final lines = csv.trim().split('\n');
    expect(lines.length, 2);
    expect(lines[1], '1,3,Aina,Pisang Mas,88,Camera,correct,,ok,'
        '2026-12-01T09:14:00Z');
  });

  test('quotes values that contain commas or quotes', () {
    final csv = ScanFeedbackExportService.buildCsv([
      row(name: 'Aina, Maisarah', corrected: 'Pisang "Raja" Udang'),
    ]);
    expect(csv, contains('"Aina, Maisarah"'));
    expect(csv, contains('"Pisang ""Raja"" Udang"'));
  });

  test('summarizes answers and ignores unanswered scans', () {
    final summary = ScanFeedbackExportService.summarize([
      row(scanId: 1, status: 'correct'),
      row(scanId: 2, status: 'correct'),
      row(scanId: 3, status: 'incorrect', corrected: 'Pisang Tanduk'),
      row(scanId: 4, status: 'unsure'),
      row(scanId: 5, status: 'unanswered'),
    ]);

    expect(summary.total, 5);
    expect(summary.correct, 2);
    expect(summary.incorrect, 1);
    expect(summary.unsure, 1);
    expect(summary.unanswered, 1);
    expect(summary.answered, 4);
    // 2 correct of 3 judged — "not sure" is not evidence either way.
    expect(summary.confirmedRate, closeTo(2 / 3, 1e-9));
  });

  test('has no confirmed rate when nothing was judged', () {
    final summary = ScanFeedbackExportService.summarize([
      row(status: 'unsure'),
      row(status: 'unanswered'),
    ]);
    expect(summary.confirmedRate, isNull);
  });
}
