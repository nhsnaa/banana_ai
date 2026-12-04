// Exports the per-scan correctness feedback stored on this device as a CSV file.
//
// The result screen asks "was this identified correctly?" after every scan. That
// answer is the only field evidence the project has about how the model behaves
// outside the test split, so a study needs it as data rather than as rows in a
// local SQLite file. This mirrors [FeedbackExportService], which exports the
// usability ratings: same header/escape discipline, same share sheet.
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// Counts a study can quote directly, with no spreadsheet work.
class ScanFeedbackSummary {
  const ScanFeedbackSummary({
    required this.total,
    required this.correct,
    required this.incorrect,
    required this.unsure,
    required this.unanswered,
  });

  final int total;
  final int correct;
  final int incorrect;
  final int unsure;
  final int unanswered;

  /// Answers that actually say something about the model.
  int get answered => correct + incorrect + unsure;

  /// Share of answered scans the user confirmed, or null when nothing was
  /// answered yet. Deliberately excludes "not sure": an unsure user is not
  /// evidence either way.
  double? get confirmedRate {
    final judged = correct + incorrect;
    if (judged == 0) return null;
    return correct / judged;
  }
}

class ScanFeedbackExportService {
  ScanFeedbackExportService({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  /// Column order is stable: reports and analysis scripts can rely on it.
  static const List<String> csvHeader = [
    'scan_id',
    'user_id',
    'user_name',
    'predicted_variety',
    'model_score',
    'source',
    'feedback_status',
    'corrected_label',
    'gemini_status',
    'scanned_at',
  ];

  /// Only this account's scans, for the same reason as the ratings export: a
  /// shared phone must not hand one participant another's answers.
  Future<List<Map<String, Object?>>> loadRows({required int userId}) async {
    final database = await _database.database;
    return database.rawQuery('''
      SELECT s.scan_id AS scan_id,
             s.user_id AS user_id,
             u.name AS user_name,
             v.name_malay AS predicted_variety,
             r.confidence_score AS model_score,
             s.scan_type AS source,
             r.feedback_status AS feedback_status,
             r.corrected_label AS corrected_label,
             r.gemini_status AS gemini_status,
             s.scanned_date AS scanned_at
      FROM scan_results r
      JOIN scans s ON s.scan_id = r.scan_id
      JOIN users u ON u.user_id = s.user_id
      LEFT JOIN banana_varieties v ON v.variety_id = r.variety_id
      WHERE s.user_id = ?
      ORDER BY s.scanned_date ASC
    ''', [userId]);
  }

  /// Builds the CSV body from rows returned by [loadRows]. Kept static and
  /// side-effect free so it can be tested without a database.
  static String buildCsv(List<Map<String, Object?>> rows) {
    final buffer = StringBuffer()..writeln(csvHeader.join(','));

    for (final row in rows) {
      buffer.writeln(
        [
          _escape(row['scan_id']?.toString() ?? ''),
          _escape(row['user_id']?.toString() ?? ''),
          _escape(row['user_name']?.toString() ?? ''),
          _escape(row['predicted_variety']?.toString() ?? ''),
          _escape(row['model_score']?.toString() ?? ''),
          _escape(row['source']?.toString() ?? ''),
          _escape(row['feedback_status']?.toString() ?? ''),
          _escape(row['corrected_label']?.toString() ?? ''),
          _escape(row['gemini_status']?.toString() ?? ''),
          _escape(row['scanned_at']?.toString() ?? ''),
        ].join(','),
      );
    }

    return buffer.toString();
  }

  static ScanFeedbackSummary summarize(List<Map<String, Object?>> rows) {
    var correct = 0;
    var incorrect = 0;
    var unsure = 0;
    var unanswered = 0;

    for (final row in rows) {
      switch (row['feedback_status']?.toString()) {
        case 'correct':
          correct++;
        case 'incorrect':
          incorrect++;
        case 'unsure':
          unsure++;
        default:
          unanswered++;
      }
    }

    return ScanFeedbackSummary(
      total: rows.length,
      correct: correct,
      incorrect: incorrect,
      unsure: unsure,
      unanswered: unanswered,
    );
  }

  /// Writes the CSV next to the app database and returns the file, or null when
  /// there is nothing to export.
  Future<File?> writeCsvFile({required int userId}) async {
    final rows = await loadRows(userId: userId);
    if (rows.isEmpty) return null;
    return _writeFile(rows);
  }

  Future<File> _writeFile(List<Map<String, Object?>> rows) async {
    final directory = await getDatabasesPath();
    final file = File(
      p.join(directory, 'bananaid_scan_feedback_${_stamp()}.csv'),
    );
    await file.writeAsString(buildCsv(rows), flush: true);
    return file;
  }

  /// Returns the exported summary, or null when there was nothing to export.
  Future<ScanFeedbackSummary?> exportAndShare({required int userId}) async {
    final rows = await loadRows(userId: userId);
    if (rows.isEmpty) return null;

    final file = await _writeFile(rows);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'BananaID scan feedback export',
      text: '${rows.length} scan(s) exported from this device.',
    );
    return summarize(rows);
  }

  static String _stamp() => DateTime.now()
      .toUtc()
      .toIso8601String()
      .replaceAll(':', '')
      .split('.')
      .first;

  static String _escape(String value) {
    if (value.isEmpty) return '';
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }
}
