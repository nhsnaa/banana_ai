// Repository for scan-history reads and writes in SQLite, including mapping
// database rows to app models and merging cloud records by cloud ID.
import 'dart:convert';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';
import 'app_database.dart';

class ScanHistoryStore {
  ScanHistoryStore({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<ScanResult>> load({required int userId}) async {
    // Join related tables and rebuild display-ready ScanResult objects.
    final database = await _database.database;
    final rows = await database.rawQuery(
      '''
      SELECT scan_results.result_id, scans.image_thumbnail, scans.scan_type, scans.scanned_date,
             scans.cloud_id,
             scan_results.confidence_score, scan_results.feedback_status,
             scan_results.corrected_label,
             scan_results.alternatives_json, scan_results.ranking_complete,
             scan_results.gemini_insight_json,
             scan_results.model_prediction_label,
             scan_results.model_prediction_confidence,
             scan_results.gemini_status,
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
        cloudId: row['cloud_id'] as String?,
        feedbackStatus: scanFeedbackStatusFromStorage(row['feedback_status']),
        correctedLabel: row['corrected_label'] as String?,
        imageThumbnailBase64: row['image_thumbnail'] as String?,
        alternatives: alternatives,
        hasCompleteTopThree: (row['ranking_complete'] as num) == 1,
        geminiInsight: _decodeGeminiInsight(
          row['gemini_insight_json'] as String?,
        ),
        modelPredictionLabel: row['model_prediction_label'] as String?,
        modelPredictionConfidence:
            (row['model_prediction_confidence'] as num?)?.round(),
        geminiStatus: row['gemini_status'] as String? ?? 'not_configured',
      );
    }).toList();
  }

  Future<int> save({
    required int userId,
    String? cloudId,
    required ScanResult scan,
    required DateTime scannedAt,
  }) async {
    // Insert scan metadata and its prediction as one database transaction.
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
        'cloud_id': cloudId,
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
        'gemini_insight_json':
            scan.geminiInsight == null
                ? null
                : jsonEncode(scan.geminiInsight!.toJson()),
        'model_prediction_label': scan.modelPredictionLabel,
        'model_prediction_confidence': scan.modelPredictionConfidence,
        'gemini_status': scan.geminiStatus,
      });
    });
  }

  Future<List<Map<String, Object?>>> loadCloudRows({
    required int userId,
  }) async {
    final database = await _database.database;
    return database.rawQuery(
      '''
      SELECT scan_results.result_id, scans.scan_id, scans.cloud_id, scans.image_thumbnail,
             scans.scan_type, scans.scanned_date,
             scan_results.confidence_score, scan_results.feedback_status,
             scan_results.corrected_label, scan_results.alternatives_json,
             scan_results.ranking_complete, scan_results.gemini_insight_json,
             scan_results.model_prediction_label,
             scan_results.model_prediction_confidence,
             scan_results.gemini_status,
             banana_varieties.name_malay
      FROM scans
      INNER JOIN scan_results ON scan_results.scan_id = scans.scan_id
      INNER JOIN banana_varieties ON banana_varieties.variety_id = scan_results.variety_id
      WHERE scans.user_id = ?
      ORDER BY scans.scanned_date DESC
      ''',
      [userId],
    );
  }

  Future<void> setCloudId({
    required int scanResultId,
    required int userId,
    required String cloudId,
  }) async {
    final database = await _database.database;
    await database.rawUpdate(
      '''
      UPDATE scans
      SET cloud_id = ?
      WHERE user_id = ?
        AND scan_id = (SELECT scan_id FROM scan_results WHERE result_id = ?)
      ''',
      [cloudId, userId, scanResultId],
    );
  }

  Future<void> upsertCloudRecord({
    required int userId,
    required String cloudId,
    required Map<String, dynamic> data,
  }) async {
    // Match by cloud ID so repeated sync events update instead of duplicate.
    final varietyName = data['variety'] as String?;
    if (varietyName == null) return;
    final scannedAt = DateTime.tryParse(data['scannedAt'] as String? ?? '');
    final scanType = data['scanType'] == 'Camera' ? 'Camera' : 'Gallery';
    final confidence = data['confidence'];
    if (confidence is! num) return;
    final feedbackValue = data['feedbackStatus'] as String? ?? 'unanswered';
    const validStatuses = {'unanswered', 'correct', 'incorrect', 'unsure'};
    final feedbackStatus =
        validStatuses.contains(feedbackValue) ? feedbackValue : 'unanswered';
    final alternatives = data['alternatives'];
    final alternativesJson = jsonEncode(
      alternatives is List
          ? alternatives
              .whereType<Map>()
              .map((entry) => {'name': entry['name'], 'score': entry['score']})
              .toList()
          : const [],
    );
    final rawGemini = data['geminiInsight'];
    final geminiJson = rawGemini is Map ? jsonEncode(rawGemini) : null;

    final database = await _database.database;
    await database.transaction((transaction) async {
      final varietyRows = await transaction.query(
        'banana_varieties',
        columns: ['variety_id'],
        where: 'name_malay = ?',
        whereArgs: [varietyName],
        limit: 1,
      );
      if (varietyRows.isEmpty) return;

      final existingScans = await transaction.query(
        'scans',
        columns: ['scan_id'],
        where: 'user_id = ? AND cloud_id = ?',
        whereArgs: [userId, cloudId],
        limit: 1,
      );
      final scanValues = {
        'image_thumbnail': data['thumbnail'] as String?,
        'scan_type': scanType,
        'scanned_date': (scannedAt ?? DateTime.now()).toIso8601String(),
      };
      final resultValues = {
        'variety_id': varietyRows.first['variety_id'],
        'confidence_score': confidence.round().clamp(0, 100),
        'is_confirmed': feedbackStatus == 'correct' ? 1 : 0,
        'feedback_status': feedbackStatus,
        'corrected_label': data['correctedLabel'] as String?,
        'alternatives_json': alternativesJson,
        'ranking_complete': data['rankingComplete'] == true ? 1 : 0,
        'gemini_insight_json': geminiJson,
        'model_prediction_label': data['modelPredictionLabel'] as String?,
        'model_prediction_confidence':
            (data['modelPredictionConfidence'] as num?)?.round(),
        'gemini_status': data['geminiStatus'] as String? ?? 'not_configured',
      };

      if (existingScans.isEmpty) {
        final scanId = await transaction.insert('scans', {
          'user_id': userId,
          'cloud_id': cloudId,
          ...scanValues,
        });
        await transaction.insert('scan_results', {
          'scan_id': scanId,
          ...resultValues,
        });
      } else {
        final scanId = existingScans.first['scan_id'] as int;
        await transaction.update(
          'scans',
          scanValues,
          where: 'scan_id = ? AND user_id = ?',
          whereArgs: [scanId, userId],
        );
        await transaction.update(
          'scan_results',
          resultValues,
          where: 'scan_id = ?',
          whereArgs: [scanId],
        );
      }
    });
  }

  Future<List<String>> cloudIds({required int userId}) async {
    final database = await _database.database;
    final rows = await database.query(
      'scans',
      columns: ['cloud_id'],
      where: 'user_id = ? AND cloud_id IS NOT NULL',
      whereArgs: [userId],
    );
    return rows.map((row) => row['cloud_id']! as String).toList();
  }

  Future<void> deleteByCloudId({
    required int userId,
    required String cloudId,
  }) async {
    final database = await _database.database;
    await database.delete(
      'scans',
      where: 'user_id = ? AND cloud_id = ?',
      whereArgs: [userId, cloudId],
    );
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

  GeminiScanInsight? _decodeGeminiInsight(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      return GeminiScanInsight.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> setFeedbackStatus({
    required int scanResultId,
    required ScanFeedbackStatus status,
    String? correctedLabel,
  }) async {
    final database = await _database.database;
    await database.update(
      'scan_results',
      {
        'is_confirmed': status == ScanFeedbackStatus.correct ? 1 : 0,
        'feedback_status': status.name,
        'corrected_label':
            status == ScanFeedbackStatus.incorrect ? correctedLabel : null,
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
