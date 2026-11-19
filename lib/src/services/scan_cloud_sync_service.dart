// Mirrors a user's scan records between Firestore and local SQLite. Firestore
// changes are applied locally, while offline writes are queued by its SDK.
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/banana_variety.dart';
import 'scan_history_store.dart';

class ScanCloudSyncService {
  ScanCloudSyncService({
    required this.userId,
    required this.localUserId,
    required ScanHistoryStore historyStore,
    FirebaseFirestore? firestore,
    required this.onHistoryChanged,
  }) : _historyStore = historyStore,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final String userId;
  final int localUserId;
  final ScanHistoryStore _historyStore;
  final FirebaseFirestore _firestore;
  final Future<void> Function() onHistoryChanged;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  bool _isDisposed = false;

  CollectionReference<Map<String, dynamic>> get _scans =>
      _firestore.collection('users').doc(userId).collection('scans');

  String createScanId() => _scans.doc().id;

  void start() {
    // Watch this user's cloud scans and enqueue older local-only scans.
    _subscription = _scans.snapshots().listen(
      _applySnapshot,
      onError: (Object error) {
        // Firestore keeps local writes queued while offline; permission and
        // configuration failures are still surfaced here for debugging.
        debugPrint('BananaID cloud history listener failed: $error');
      },
    );
    unawaited(_uploadLegacyScans());
  }

  Future<void> _applySnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    // Mirror Firestore changes into SQLite, then notify the UI to reload.
    if (_isDisposed) return;
    try {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.removed) {
          await _historyStore.deleteByCloudId(
            userId: localUserId,
            cloudId: change.doc.id,
          );
        } else {
          final data = change.doc.data();
          if (data == null) continue;
          await _historyStore.upsertCloudRecord(
            userId: localUserId,
            cloudId: change.doc.id,
            data: data,
          );
        }
      }
      if (!_isDisposed) await onHistoryChanged();
    } catch (error) {
      debugPrint('BananaID could not update local history from cloud: $error');
    }
  }

  void uploadScan({
    required String cloudId,
    required ScanResult scan,
    required DateTime scannedAt,
  }) {
    _queueSet(cloudId, {
      'variety': scan.variety.name,
      'confidence': scan.confidence,
      'thumbnail': scan.imageThumbnailBase64,
      'scanType': scan.source,
      'scannedAt': scannedAt.toIso8601String(),
      'feedbackStatus': scan.feedbackStatus.name,
      'correctedLabel': scan.correctedLabel,
      'alternatives':
          scan.alternatives
              .map(
                (alternative) => {
                  'name': alternative.name,
                  'score': alternative.score,
                },
              )
              .toList(),
      'rankingComplete': scan.hasCompleteTopThree,
      'geminiInsight': scan.geminiInsight?.toJson(),
      'modelPredictionLabel': scan.modelPredictionLabel,
      'modelPredictionConfidence': scan.modelPredictionConfidence,
      'geminiStatus': scan.geminiStatus,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> syncLocalResult(int scanResultId) async {
    final rows = await _historyStore.loadCloudRows(userId: localUserId);
    final matching = rows.where((row) => row['result_id'] == scanResultId);
    if (matching.isEmpty) return;
    final row = matching.first;
    final cloudId = row['cloud_id'] as String?;
    if (cloudId == null) return;
    _queueSet(cloudId, _payloadFromRow(row));
  }

  void deleteScans(Iterable<String> cloudIds) {
    for (final cloudId in cloudIds) {
      unawaited(
        _scans.doc(cloudId).delete().catchError((Object error) {
          debugPrint('BananaID cloud scan delete is queued or failed: $error');
        }),
      );
    }
  }

  Future<void> _uploadLegacyScans() async {
    // Assign stable cloud IDs to older records and queue them for upload.
    try {
      final rows = await _historyStore.loadCloudRows(userId: localUserId);
      for (final row in rows) {
        if (_isDisposed) return;
        if (row['cloud_id'] != null) continue;
        final resultId = row['result_id'] as int?;
        if (resultId == null) continue;
        final cloudId = createScanId();
        await _historyStore.setCloudId(
          scanResultId: resultId,
          userId: localUserId,
          cloudId: cloudId,
        );
        final latestRows = await _historyStore.loadCloudRows(
          userId: localUserId,
        );
        final latestRow = latestRows.firstWhere(
          (item) => item['result_id'] == resultId,
        );
        _queueSet(cloudId, _payloadFromRow(latestRow));
      }
    } catch (error) {
      debugPrint(
        'BananaID could not queue existing scans for cloud sync: $error',
      );
    }
  }

  Map<String, dynamic> _payloadFromRow(Map<String, Object?> row) {
    final alternativesJson = row['alternatives_json'] as String?;
    List<dynamic> alternatives = const [];
    if (alternativesJson != null && alternativesJson.isNotEmpty) {
      try {
        alternatives = jsonDecode(alternativesJson) as List<dynamic>;
      } on FormatException {
        alternatives = const [];
      } on TypeError {
        alternatives = const [];
      }
    }
    return {
      'variety': row['name_malay'],
      'confidence': (row['confidence_score'] as num).round(),
      'thumbnail': row['image_thumbnail'],
      'scanType': row['scan_type'],
      'scannedAt': row['scanned_date'],
      'feedbackStatus': row['feedback_status'],
      'correctedLabel': row['corrected_label'],
      'alternatives': alternatives,
      'rankingComplete': (row['ranking_complete'] as num) == 1,
      'geminiInsight':
          row['gemini_insight_json'] == null
              ? null
              : jsonDecode(row['gemini_insight_json'] as String),
      'modelPredictionLabel': row['model_prediction_label'],
      'modelPredictionConfidence': row['model_prediction_confidence'],
      'geminiStatus': row['gemini_status'],
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  void _queueSet(String cloudId, Map<String, dynamic> data) {
    unawaited(
      _scans.doc(cloudId).set(data).catchError((Object error) {
        // Firestore writes are persisted locally and retried when connectivity
        // returns; this callback reports rejected writes such as bad rules.
        debugPrint('BananaID cloud scan write is queued or failed: $error');
      }),
    );
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _subscription?.cancel();
  }
}
