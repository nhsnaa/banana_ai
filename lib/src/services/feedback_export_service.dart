// Exports the usability ratings stored on this device as a CSV file.
//
// The ratings recorded by the feedback screen live only in the local SQLite
// database, so a study needs a way to lift them off the phone. This service
// reads them, builds a spreadsheet-friendly CSV, and hands the file to the
// system share sheet (or any installed file handler).
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class FeedbackExportService {
  FeedbackExportService({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  /// Column order is stable: reports and analysis scripts can rely on it.
  static const List<String> csvHeader = [
    'user_id',
    'user_name',
    'ease_of_use',
    'accuracy',
    'usefulness',
    'satisfaction',
    'average',
    'comment',
    'submitted_at',
  ];

  /// Only this account's rows: the consent notice promises that other
  /// participants cannot see your answers, and a shared demo phone would
  /// otherwise put everyone's ratings in one file.
  Future<List<Map<String, Object?>>> loadRows({required int userId}) async {
    final database = await _database.database;
    return database.rawQuery('''
      SELECT f.user_id AS user_id,
             u.name AS user_name,
             f.ease_of_use_rating AS ease_of_use,
             f.accuracy_rating AS accuracy,
             f.usefulness_rating AS usefulness,
             f.satisfaction_rating AS satisfaction,
             f.comment AS comment,
             f.submitted_at AS submitted_at
      FROM feedback f
      JOIN users u ON u.user_id = f.user_id
      WHERE f.user_id = ?
      ORDER BY f.submitted_at ASC
    ''', [userId]);
  }

  /// Builds the CSV body from rows returned by [loadRows]. Kept static and
  /// side-effect free so it can be tested without a database.
  static String buildCsv(List<Map<String, Object?>> rows) {
    final buffer = StringBuffer()..writeln(csvHeader.join(','));

    for (final row in rows) {
      final ratings = [
        _asInt(row['ease_of_use']),
        _asInt(row['accuracy']),
        _asInt(row['usefulness']),
        _asInt(row['satisfaction']),
      ];
      final measured = ratings.whereType<int>().toList();
      final average =
          measured.isEmpty
              ? ''
              : (measured.reduce((a, b) => a + b) / measured.length)
                  .toStringAsFixed(2);

      buffer.writeln(
        [
          _escape(row['user_id']?.toString() ?? ''),
          _escape(row['user_name']?.toString() ?? ''),
          _escape(row['ease_of_use']?.toString() ?? ''),
          _escape(row['accuracy']?.toString() ?? ''),
          _escape(row['usefulness']?.toString() ?? ''),
          _escape(row['satisfaction']?.toString() ?? ''),
          average,
          _escape(row['comment']?.toString() ?? ''),
          _escape(row['submitted_at']?.toString() ?? ''),
        ].join(','),
      );
    }

    return buffer.toString();
  }

  /// Writes the CSV next to the app database and returns the file, or null when
  /// there is nothing to export.
  Future<File?> writeCsvFile({required int userId}) async {
    final rows = await loadRows(userId: userId);
    if (rows.isEmpty) return null;

    final directory = await getDatabasesPath();
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '')
        .split('.')
        .first;
    final file = File(p.join(directory, 'bananaid_feedback_$stamp.csv'));
    await file.writeAsString(buildCsv(rows), flush: true);
    return file;
  }

  /// Returns the number of exported responses (0 when there was nothing to do).
  Future<int> exportAndShare({required int userId}) async {
    final file = await writeCsvFile(userId: userId);
    if (file == null) return 0;

    final rows = await loadRows(userId: userId);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'BananaID feedback export',
      text: '${rows.length} response(s) exported from this device.',
    );
    return rows.length;
  }

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String _escape(String value) {
    if (value.isEmpty) return '';
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }
}
