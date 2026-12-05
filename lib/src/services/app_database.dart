// Opens and migrates the on-device SQLite database, including users, varieties,
// scans, scan results, feedback, and model-performance tables.
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../data/banana_data.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const _databaseName = 'banana_id.db';
  static const _databaseVersion = 11;

  Database? _database;

  Future<Database> get database async {
    // Open one shared database connection on first use; reuse it afterward.
    final database = _database;
    if (database != null) return database;

    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);
    final openedDatabase = await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
    await _seedBananaVarieties(openedDatabase);
    _database = openedDatabase;
    return openedDatabase;
  }

  Future<void> _upgradeSchema(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    // Apply only schema changes newer than this device's installed version.
    if (oldVersion < 2) {
      // Version 1 used this field for model confidence. Version 2 reserves it
      // for an explicit user confirmation after reviewing a result.
      await database.update('scan_results', {'is_confirmed': 0});
    }
    if (oldVersion < 3) {
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN alternatives_json TEXT',
      );
    }
    if (oldVersion < 4) {
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN ranking_complete INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 5) {
      await database.execute(
        "ALTER TABLE scan_results ADD COLUMN feedback_status TEXT NOT NULL DEFAULT 'unanswered'",
      );
      await database.execute('''
        UPDATE scan_results
        SET feedback_status = CASE
          WHEN is_confirmed = 1 THEN 'correct'
          ELSE 'unanswered'
        END
      ''');
    }
    if (oldVersion < 6) {
      await database.execute('ALTER TABLE users ADD COLUMN firebase_uid TEXT');
      await database.execute(
        'CREATE UNIQUE INDEX users_firebase_uid_unique ON users(firebase_uid)',
      );
    }
    if (oldVersion < 7) {
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN corrected_label TEXT',
      );
    }
    if (oldVersion < 8) {
      await database.execute('ALTER TABLE scans ADD COLUMN cloud_id TEXT');
      await _createScanCloudIndex(database);
    }
    if (oldVersion < 9) {
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN gemini_insight_json TEXT',
      );
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN model_prediction_label TEXT',
      );
      await database.execute(
        'ALTER TABLE scan_results ADD COLUMN model_prediction_confidence INTEGER',
      );
    }
    if (oldVersion < 10) {
      await database.execute(
        "ALTER TABLE scan_results ADD COLUMN gemini_status TEXT NOT NULL DEFAULT 'not_configured'",
      );
    }
    if (oldVersion < 11) {
      await _createActivityLog(database);
    }
  }

  /// Anonymous activity log: what happened, when, and on which install.
  ///
  /// It deliberately stores no user id and no image, so the record can support a
  /// usability evaluation without becoming another copy of the participant's
  /// identity. See docs/activity_log.md.
  /// The cloud id index is created on a fresh install and when upgrading from a
  /// version that predates the column. Both paths used to spell the SQL out
  /// separately, which made the schema look duplicated.
  Future<void> _createScanCloudIndex(Database database) async {
    await database.execute(
      'CREATE INDEX scans_cloud_id_index ON scans(cloud_id)',
    );
  }

  Future<void> _createActivityLog(Database database) async {
    await database.execute('''
      CREATE TABLE activity_log (
        entry_id INTEGER PRIMARY KEY AUTOINCREMENT,
        device_id TEXT NOT NULL,
        event TEXT NOT NULL,
        detail TEXT,
        occurred_at TEXT NOT NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX activity_log_device_time ON activity_log(device_id, occurred_at)',
    );
  }

  Future<void> _seedBananaVarieties(Database database) async {
    // Insert reference varieties once, ignoring names already in the table.
    final batch = database.batch();
    for (final variety in bananaVarieties) {
      batch.insert('banana_varieties', {
        'name_english': variety.name.replaceFirst('Pisang ', ''),
        'name_malay': variety.name,
        'description': variety.description,
        'characteristics': variety.texture,
        'taste_profile': variety.flavour,
        'common_uses': variety.commonUses.join(', '),
        'image_url': null,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _createSchema(Database database, int version) async {
    // Define local account, variety, scan, result, feedback, and metric tables.
    await database.execute('''
      CREATE TABLE users (
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        firebase_uid TEXT UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE banana_varieties (
        variety_id INTEGER PRIMARY KEY AUTOINCREMENT,
        name_english TEXT NOT NULL,
        name_malay TEXT NOT NULL UNIQUE,
        description TEXT,
        characteristics TEXT,
        taste_profile TEXT,
        common_uses TEXT,
        image_url TEXT
      )
    ''');

    await database.execute('''
      CREATE TABLE scans (
        scan_id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        image_path TEXT,
        image_thumbnail TEXT,
        cloud_id TEXT,
        scan_type TEXT NOT NULL CHECK (scan_type IN ('Camera', 'Gallery')),
        scanned_date TEXT NOT NULL,
        location TEXT,
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
      )
    ''');
    await _createScanCloudIndex(database);

    await database.execute('''
      CREATE TABLE scan_results (
        result_id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id INTEGER NOT NULL,
        variety_id INTEGER NOT NULL,
        confidence_score INTEGER NOT NULL CHECK (confidence_score BETWEEN 0 AND 100),
        is_confirmed INTEGER NOT NULL DEFAULT 0 CHECK (is_confirmed IN (0, 1)),
        feedback_status TEXT NOT NULL DEFAULT 'unanswered'
          CHECK (feedback_status IN ('unanswered', 'correct', 'incorrect', 'unsure')),
        corrected_label TEXT,
        alternatives_json TEXT,
        ranking_complete INTEGER NOT NULL DEFAULT 0 CHECK (ranking_complete IN (0, 1)),
        gemini_insight_json TEXT,
        model_prediction_label TEXT,
        model_prediction_confidence INTEGER,
        gemini_status TEXT NOT NULL DEFAULT 'not_configured',
        FOREIGN KEY (scan_id) REFERENCES scans(scan_id) ON DELETE CASCADE,
        FOREIGN KEY (variety_id) REFERENCES banana_varieties(variety_id)
      )
    ''');

    await database.execute('''
      CREATE TABLE feedback (
        feedback_id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        ease_of_use_rating INTEGER NOT NULL CHECK (ease_of_use_rating BETWEEN 1 AND 5),
        accuracy_rating INTEGER NOT NULL CHECK (accuracy_rating BETWEEN 1 AND 5),
        usefulness_rating INTEGER NOT NULL CHECK (usefulness_rating BETWEEN 1 AND 5),
        satisfaction_rating INTEGER NOT NULL CHECK (satisfaction_rating BETWEEN 1 AND 5),
        comment TEXT,
        submitted_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
      )
    ''');

    await _createActivityLog(database);

    await database.execute('''
      CREATE TABLE model_performance (
        metric_id INTEGER PRIMARY KEY AUTOINCREMENT,
        variety_id INTEGER NOT NULL,
        accuracy REAL NOT NULL,
        precision_score REAL NOT NULL,
        recall REAL NOT NULL,
        f1_score REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (variety_id) REFERENCES banana_varieties(variety_id)
      )
    ''');
  }
}
