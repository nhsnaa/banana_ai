// Records what the app did, anonymously, so a usability session leaves evidence.
//
// A UAT sheet asks "did the participant scan a banana, and how long did it take?".
// Observed by hand that answer is a guess; recorded here it is a timestamp. What
// this cannot record is whether the participant understood what they saw, so
// observation notes remain part of the method.
//
// No user id and no image bytes are stored. The only link between sessions and a
// person is device_id, a random value created once per install; the researcher
// writes "P01 = 9f3ac1" on the paper sheet if the two need connecting.
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// Event names are constants: a typo in a string literal would silently create a
/// second event that no analysis script knows about.
class ActivityEvent {
  static const scanStarted = 'scan_started';
  static const scanCompleted = 'scan_completed';
  static const scanFailed = 'scan_failed';
  static const noticeShown = 'notice_shown';
  static const noticeAccepted = 'notice_accepted';
  static const noticeDeclined = 'notice_declined';
  static const feedbackAnswered = 'feedback_answered';
  static const historyOpened = 'history_opened';
  static const exportUsed = 'export_used';
  static const withdrawalUsed = 'withdrawal_used';
}

class ActivityLogService {
  ActivityLogService({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  static const _deviceIdKey = 'banana_ai_device_id';

  /// Stable per install, and deliberately not derived from the account.
  Future<String> deviceId() async {
    final preferences = await SharedPreferences.getInstance();
    final existing = preferences.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = _randomId();
    await preferences.setString(_deviceIdKey, generated);
    return generated;
  }

  /// Never throws: instrumentation must not be able to break a scan. A failure
  /// here costs evidence, not function.
  Future<void> record(String event, {Map<String, Object?>? detail}) async {
    try {
      final database = await _database.database;
      await database.insert('activity_log', {
        'device_id': await deviceId(),
        'event': event,
        'detail': detail == null || detail.isEmpty ? null : _encode(detail),
        'occurred_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (error) {
      debugPrint('Activity log skipped ($event): $error');
    }
  }

  Future<List<Map<String, Object?>>> loadRows() async {
    final database = await _database.database;
    return database.query(
      'activity_log',
      orderBy: 'occurred_at ASC',
    );
  }

  static const csvHeader = [
    'device_id',
    'event',
    'detail',
    'occurred_at',
  ];

  /// Static and side-effect free so the shape can be tested without a database.
  static String buildCsv(List<Map<String, Object?>> rows) {
    final buffer = StringBuffer()..writeln(csvHeader.join(','));
    for (final row in rows) {
      buffer.writeln(
        [
          _escape(row['device_id']?.toString() ?? ''),
          _escape(row['event']?.toString() ?? ''),
          _escape(row['detail']?.toString() ?? ''),
          _escape(row['occurred_at']?.toString() ?? ''),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  Future<File?> writeCsvFile() async {
    final rows = await loadRows();
    if (rows.isEmpty) return null;

    final directory = await getDatabasesPath();
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '')
        .split('.')
        .first;
    final file = File(p.join(directory, 'bananaid_activity_$stamp.csv'));
    await file.writeAsString(buildCsv(rows), flush: true);
    return file;
  }

  Future<int> exportAndShare() async {
    final rows = await loadRows();
    if (rows.isEmpty) return 0;
    final file = await writeCsvFile();
    if (file == null) return 0;
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'BananaID activity log',
      text: '${rows.length} event(s) exported from this device.',
    );
    return rows.length;
  }

  static String _randomId() {
    final random = Random.secure();
    return List.generate(
      8,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  /// Flat `key=value; key=value` text: readable in a spreadsheet and in a script,
  /// without a JSON parser or a schema.
  static String _encode(Map<String, Object?> detail) => detail.entries
      .map((entry) => '${entry.key}=${entry.value}')
      .join('; ');

  static String _escape(String value) {
    if (value.isEmpty) return '';
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }
}
