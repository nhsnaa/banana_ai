// Deletes everything one participant contributed.
//
// The data notice promises that a participant can withdraw and have their data
// removed, including records already synced to the cloud. A promise that only
// exists in prose is not a promise, so this service performs it: rows on this
// device first, then the mirrored documents in Firestore.
//
// Local deletion runs first and must succeed; if the cloud step fails the caller
// is told, rather than shown a success message over a half-finished job.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'app_database.dart';
import 'scan_history_store.dart';

class WithdrawalResult {
  const WithdrawalResult({required this.cloudDeleted, this.cloudError});

  /// Documents removed from Firestore. Zero when the account was never signed in
  /// to the cloud, or when nothing had been synced.
  final int cloudDeleted;

  /// Non-null when the device was cleared but the cloud copy was not.
  final Object? cloudError;

  bool get isComplete => cloudError == null;
}

class DataWithdrawalService {
  DataWithdrawalService({AppDatabase? database, ScanHistoryStore? history})
    : _database = database ?? AppDatabase.instance,
      _history = history ?? ScanHistoryStore();

  final AppDatabase _database;
  final ScanHistoryStore _history;

  Future<WithdrawalResult> withdrawAll({required int userId}) async {
    // 1. Scans and their results on this device. scan_results follows through the
    //    ON DELETE CASCADE declared in the schema, and PRAGMA foreign_keys is on.
    await _history.clear(userId: userId);

    // 2. Usability survey rows, which hang off users rather than scans.
    final database = await _database.database;
    await database.delete(
      'feedback',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    // 3. The activity log stores no user id, by design, so its rows cannot be
    //    attributed to one participant. Withdrawal therefore clears the whole
    //    local log: keeping it would leave that participant's session behind.
    await database.delete('activity_log');

    // 4. The cloud copy, addressed by the Firebase uid recorded at sign-in.
    final uidRows = await database.query(
      'users',
      columns: ['firebase_uid'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    final firebaseUid = uidRows.isEmpty
        ? null
        : uidRows.first['firebase_uid'] as String?;

    if (firebaseUid == null || firebaseUid.isEmpty) {
      return const WithdrawalResult(cloudDeleted: 0);
    }

    try {
      final scans = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUid)
          .collection('scans')
          .get();

      if (scans.docs.isEmpty) {
        return const WithdrawalResult(cloudDeleted: 0);
      }

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in scans.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      return WithdrawalResult(cloudDeleted: scans.docs.length);
    } catch (error) {
      debugPrint('Cloud withdrawal failed: $error');
      return WithdrawalResult(cloudDeleted: 0, cloudError: error);
    }
  }
}
