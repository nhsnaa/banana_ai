import 'dart:convert';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';
import 'app_database.dart';

class ScanHistoryStore {
  ScanHistoryStore({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<ScanResult>> load({required int userId}) async {
    final database = await _database.database;
    final rows = await database.rawQuery(
      '''
      SELECT scan_results.result_id, scans.image_thumbnail, scans.scan_type, scans.scanned_date,
             scan_results.confidence_score, scan_results.feedback_status,
             scan_results.alternatives_json, scan_results.ranking_complete,
             banana_varieties.name_malay
      FROM scans
      INNER JOIN scan_results ON scan_results.scan_id = scans.scan_id
      INNER JOIN banana_varieties ON banana_varieties.variety_id = scan_results.variety_id
      WHERE scans.user_id = ?
      ORDER BY scans.scanned_date DESC
    ''',
      [userId],
    );

    return rows.map((row) {
      final name = row['name_malay'] as String;
      final variety = bananaVarieties.firstWhere(
        (item) => item.name == name,
        orElse: () => bananaVarieties.first,
      );
      final scannedAt =
          DateTime.tryParse(row['scanned_date'] as String) ?? DateTime.now();
      final alternatives = _decodeAlternatives(
        row['alternatives_json'] as String?,
      );
      return ScanResult(
        variety: variety,
        confidence: (row['confidence_score'] as num).round(),
        dateLabel: _formatDate(scannedAt),
        source: row['scan_type'] as String,
        verified: (row['confidence_score'] as num) >= 70,
        scanResultId: row['result_id'] as int,
        feedbackStatus: scanFeedbackStatusFromStorage(row['feedback_status']),
        imageThumbnailBase64: row['image_thumbnail'] as String?,
        alternatives: alternatives,
        hasCompleteTopThree: (row['ranking_complete'] as num) == 1,
      );
    }).toList();
  }

  Future<int> save({
    required int userId,
    required ScanResult scan,
    required DateTime scannedAt,
  }) async {
    final database = await _database.database;
    return database.transaction((transaction) async {
      final varietyRows = await transaction.query(
        'banana_varieties',
        columns: ['variety_id'],
        where: 'name_malay = ?',
        whereArgs: [scan.variety.name],
        limit: 1,
      );
      if (varietyRows.isEmpty) {
        throw StateError('The selected banana variety is not available.');
      }

      final scanId = await transaction.insert('scans', {
        'user_id': userId,
        'image_thumbnail': scan.imageThumbnailBase64,
        'scan_type': scan.source == 'Camera' ? 'Camera' : 'Gallery',
        'scanned_date': scannedAt.toIso8601String(),
      });
      return transaction.insert('scan_results', {
        'scan_id': scanId,
        'variety_id': varietyRows.first['variety_id'],
        'confidence_score': scan.confidence,
        'is_confirmed':
            scan.feedbackStatus == ScanFeedbackStatus.correct ? 1 : 0,
        'feedback_status': scan.feedbackStatus.name,
        'alternatives_json': jsonEncode(
          scan.alternatives
              .map(
                (alternative) => {
                  'name': alternative.name,
                  'score': alternative.score,
                },
              )
              .toList(),
        ),
        'ranking_complete': scan.hasCompleteTopThree ? 1 : 0,
      });
    });
  }

  List<PredictionAlternative> _decodeAlternatives(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      final decoded = jsonDecode(json) as List<dynamic>;
      return decoded
          .map((item) {
            final entry = item as Map<String, dynamic>;
            return PredictionAlternative(
              name: entry['name'] as String,
              score: (entry['score'] as num).round(),
            );
          })
          .toList(growable: false);
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  Future<void> setFeedbackStatus({
    required int scanResultId,
    required ScanFeedbackStatus status,
  }) async {
    final database = await _database.database;
    await database.update(
      'scan_results',
      {
        'is_confirmed': status == ScanFeedbackStatus.correct ? 1 : 0,
        'feedback_status': status.name,
      },
      where: 'result_id = ?',
      whereArgs: [scanResultId],
    );
  }

  Future<void> delete({required int userId, required int scanResultId}) async {
    final database = await _database.database;
    await database.rawDelete(
      '''
      DELETE FROM scans
      WHERE user_id = ?
        AND scan_id = (
          SELECT scan_id FROM scan_results WHERE result_id = ?
        )
    ''',
      [userId, scanResultId],
    );
  }

  Future<void> clear({required int userId}) async {
    final database = await _database.database;
    await database.delete('scans', where: 'user_id = ?', whereArgs: [userId]);
  }

  String _formatDate(DateTime value) {
    final now = DateTime.now();
    final isToday =
        now.year == value.year &&
        now.month == value.month &&
        now.day == value.day;
    final hour =
        value.hour > 12 ? value.hour - 12 : (value.hour == 0 ? 12 : value.hour);
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return isToday
        ? 'Today, $hour:$minute $suffix'
        : '${value.day}/${value.month}/${value.year}, $hour:$minute $suffix';
  }
}
