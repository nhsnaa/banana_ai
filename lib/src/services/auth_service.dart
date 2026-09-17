import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_user.dart';
import 'app_database.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({AppDatabase? database, FlutterSecureStorage? secureStorage})
      : _database = database ?? AppDatabase.instance,
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _sessionUserIdKey = 'banana_ai_current_user_id';

  final AppDatabase _database;
  final FlutterSecureStorage _secureStorage;

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    _validateRegistration(normalizedName, normalizedEmail, password);

    final database = await _database.database;
    final now = DateTime.now().toIso8601String();
    final passwordHash = _hashNewPassword(password);

    try {
      final userId = await database.insert('users', {
        'name': normalizedName,
        'email': normalizedEmail,
        'password_hash': passwordHash,
        'created_at': now,
      });
      final user = AppUser(
        id: userId,
        name: normalizedName,
        email: normalizedEmail,
        createdAt: DateTime.parse(now),
      );
      await _saveSession(user.id);
      return user;
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const AuthException('An account with this email already exists.');
      }
      rethrow;
    }
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Enter both your email and password.');
    }

    final database = await _database.database;
    final rows = await database.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (rows.isEmpty || !_matchesPassword(password, rows.first['password_hash']! as String)) {
      throw const AuthException('Email or password is incorrect.');
    }

    final user = AppUser.fromMap(rows.first);
    await _saveSession(user.id);
    return user;
  }

  Future<AppUser?> currentUser() async {
    final storedId = await _secureStorage.read(key: _sessionUserIdKey);
    final userId = int.tryParse(storedId ?? '');
    if (userId == null) return null;

    final database = await _database.database;
    final rows = await database.query(
      'users',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      await signOut();
      return null;
    }
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser> updateProfile({
    required int userId,
    required String name,
    required String email,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      throw const AuthException('Enter your display name.');
    }
    if (!normalizedEmail.contains('@') || !normalizedEmail.contains('.')) {
      throw const AuthException('Enter a valid email address.');
    }

    final database = await _database.database;
    try {
      await database.update(
        'users',
        {'name': normalizedName, 'email': normalizedEmail},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const AuthException('An account with this email already exists.');
      }
      rethrow;
    }

    final rows = await database.query(
      'users',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Your account could not be found.');
    }
    return AppUser.fromMap(rows.first);
  }

  Future<void> signOut() => _secureStorage.delete(key: _sessionUserIdKey);

  Future<void> _saveSession(int userId) {
    return _secureStorage.write(key: _sessionUserIdKey, value: userId.toString());
  }

  void _validateRegistration(String name, String email, String password) {
    if (name.isEmpty) {
      throw const AuthException('Enter your display name.');
    }
    if (!email.contains('@') || !email.contains('.')) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must contain at least 6 characters.');
    }
  }

  String _hashNewPassword(String password) {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final saltText = base64UrlEncode(salt);
    final digest = sha256.convert(utf8.encode('$saltText:$password'));
    return '$saltText:${digest.toString()}';
  }

  bool _matchesPassword(String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;
    final digest = sha256.convert(utf8.encode('${parts.first}:$password'));
    return digest.toString() == parts.last;
  }
}
