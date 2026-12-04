import 'package:banana_ai/src/services/activity_log_service.dart';
import 'package:flutter_test/flutter_test.dart';

// The activity log is evidence, so its file shape is fixed: an analysis script in
// tools/ reads this header, and a renamed column would break it silently.
void main() {
  test('header is stable and rows keep their order', () {
    final csv = ActivityLogService.buildCsv([
      {
        'device_id': '9f3ac1',
        'event': 'scan_started',
        'detail': 'source=Camera',
        'occurred_at': '2026-12-05T01:00:00.000Z',
      },
      {
        'device_id': '9f3ac1',
        'event': 'scan_completed',
        'detail': 'ms=3120; confidence=94',
        'occurred_at': '2026-12-05T01:00:03.000Z',
      },
    ]);

    final lines = csv.trim().split('\n');
    expect(lines.first, 'device_id,event,detail,occurred_at');
    expect(lines[1], '9f3ac1,scan_started,source=Camera,'
        '2026-12-05T01:00:00.000Z');
    expect(lines[2], '9f3ac1,scan_completed,ms=3120; confidence=94,'
        '2026-12-05T01:00:03.000Z');
  });

  test('a null detail is written as an empty field, not "null"', () {
    final csv = ActivityLogService.buildCsv([
      {
        'device_id': 'abc',
        'event': 'history_opened',
        'detail': null,
        'occurred_at': '2026-12-05T01:00:00.000Z',
      },
    ]);

    expect(csv, isNot(contains('null')));
    expect(csv.trim().split('\n').last, 'abc,history_opened,,'
        '2026-12-05T01:00:00.000Z');
  });

  test('commas in a detail value are quoted', () {
    final csv = ActivityLogService.buildCsv([
      {
        'device_id': 'abc',
        'event': 'scan_failed',
        'detail': 'error=StateError, retry=true',
        'occurred_at': '2026-12-05T01:00:00.000Z',
      },
    ]);

    expect(csv, contains('"error=StateError, retry=true"'));
  });
}
