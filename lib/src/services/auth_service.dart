// Authentication boundary: uses Firebase Auth for accounts and SQLite for a
// local profile/cache used by the rest of the app.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
  AuthService({
    AppDatabase? database,
    FirebaseAuth? firebaseAuth,
    FlutterSecureStorage? secureStorage,
  }) : _database = database ?? AppDatabase.instance,
       _firebaseAuthOverride = firebaseAuth,
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _sessionUserIdKey = 'banana_ai_current_user_id';

  // Resolved on first use, not in the constructor: a screen that owns an
  // AuthService (and any widget test that builds it) must not require a live
  // Firebase app just to render. Google sign-in is initialised lazily for the
  // same reason.
  static Future<void>? _googleSignInInitialization;

  static Future<void> _ensureGoogleSignIn() =>
      _googleSignInInitialization ??= GoogleSignIn.instance.initialize();

  final AppDatabase _database;
  final FirebaseAuth? _firebaseAuthOverride;
  final FlutterSecureStorage _secureStorage;

  FirebaseAuth get _firebaseAuth =>
      _firebaseAuthOverride ?? FirebaseAuth.instance;

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    _validateRegistration(normalizedName, normalizedEmail, password);

    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthException(
          'The account could not be created. Try again.',
        );
      }
      await firebaseUser.updateDisplayName(normalizedName);
      await firebaseUser.reload();
      return _syncLocalProfile(_firebaseAuth.currentUser ?? firebaseUser);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageForFirebaseError(error));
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

    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthException('Unable to sign in. Please try again.');
      }
      return _syncLocalProfile(firebaseUser);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found' ||
          error.code == 'invalid-credential') {
        final migratedUser = await _migrateLegacyAccount(
          normalizedEmail,
          password,
        );
        if (migratedUser != null) return migratedUser;
      }
      throw AuthException(_messageForFirebaseError(error));
    }
  }

  Future<AppUser?> signInWithGoogle() async {
    try {
      await _ensureGoogleSignIn();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthException(
          'Google sign-in is not supported on this platform.',
        );
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        throw const AuthException(
          'Google did not provide a sign-in token. Try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AuthException(
          'Unable to sign in with Google. Please try again.',
        );
      }
      return _syncLocalProfile(firebaseUser);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageForFirebaseError(error));
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const AuthException(
        'Google sign-in could not be completed. Please try again.',
      );
    }
  }

  Future<AppUser?> currentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) {
      await _clearLegacySession();
      return null;
    }
    return _syncLocalProfile(firebaseUser);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.contains('@') || !normalizedEmail.contains('.')) {
      throw const AuthException('Enter a valid email address.');
    }

    try {
      await _firebaseAuth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthException(_messageForFirebaseError(error));
    }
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

    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) {
      throw const AuthException('Please sign in again to update your profile.');
    }

    try {
      await firebaseUser.updateDisplayName(normalizedName);
      if (normalizedEmail != firebaseUser.email?.toLowerCase()) {
        await firebaseUser.verifyBeforeUpdateEmail(normalizedEmail);
      }
      await firebaseUser.reload();
      final refreshedUser = _firebaseAuth.currentUser;
      if (refreshedUser == null) {
        throw const AuthException(
          'Please sign in again to update your profile.',
        );
      }
      final database = await _database.database;
      await database.update(
        'users',
        {
          'name': normalizedName,
          'email': refreshedUser.email?.trim().toLowerCase() ?? normalizedEmail,
        },
        where: 'user_id = ? AND firebase_uid = ?',
        whereArgs: [userId, refreshedUser.uid],
      );
      final rows = await database.query(
        'users',
        where: 'user_id = ? AND firebase_uid = ?',
        whereArgs: [userId, refreshedUser.uid],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const AuthException('Your account could not be found.');
      }
      return AppUser.fromMap(rows.first);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageForFirebaseError(error));
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const AuthException('An account with this email already exists.');
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    try {
      await _ensureGoogleSignIn();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Firebase sign-out remains complete if Google sign-out is unavailable.
    }
    await _clearLegacySession();
  }

  Future<AppUser?> _migrateLegacyAccount(String email, String password) async {
    final database = await _database.database;
    final rows = await database.query(
      'users',
      columns: ['user_id', 'name', 'email', 'password_hash', 'firebase_uid'],
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final legacyHash = row['password_hash']! as String;
    if (row['firebase_uid'] != null ||
        legacyHash.isEmpty ||
        !_matchesPassword(password, legacyHash)) {
      return null;
    }

    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) return null;
      await firebaseUser.updateDisplayName(row['name']! as String);
      await firebaseUser.reload();
      return _syncLocalProfile(_firebaseAuth.currentUser ?? firebaseUser);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use') return null;
      throw AuthException(_messageForFirebaseError(error));
    }
  }

  Future<AppUser> _syncLocalProfile(User firebaseUser) async {
    // Keep a local SQLite ID for foreign keys; Firebase UID identifies this
    // account in Firestore paths and security rules.
    final email = firebaseUser.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw const AuthException('Your account does not have an email address.');
    }

    final database = await _database.database;
    final byUid = await database.query(
      'users',
      where: 'firebase_uid = ?',
      whereArgs: [firebaseUser.uid],
      limit: 1,
    );
    final byEmail =
        byUid.isEmpty
            ? await database.query(
              'users',
              where: 'email = ?',
              whereArgs: [email],
              limit: 1,
            )
            : const <Map<String, Object?>>[];
    final existing = byUid.isNotEmpty ? byUid : byEmail;
    final displayName = firebaseUser.displayName?.trim();

    if (existing.isNotEmpty) {
      final row = existing.first;
      await database.update(
        'users',
        {
          'name':
              displayName == null || displayName.isEmpty
                  ? row['name']
                  : displayName,
          'email': email,
          'firebase_uid': firebaseUser.uid,
          'password_hash': '',
        },
        where: 'user_id = ?',
        whereArgs: [row['user_id']],
      );
      final rows = await database.query(
        'users',
        where: 'user_id = ?',
        whereArgs: [row['user_id']],
        limit: 1,
      );
      return AppUser.fromMap(rows.first);
    }

    final now = DateTime.now().toIso8601String();
    final userId = await database.insert('users', {
      'name':
          displayName == null || displayName.isEmpty
              ? email.split('@').first
              : displayName,
      'email': email,
      'password_hash': '',
      'firebase_uid': firebaseUser.uid,
      'created_at':
          firebaseUser.metadata.creationTime?.toIso8601String() ?? now,
    });
    final rows = await database.query(
      'users',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return AppUser.fromMap(rows.first);
  }

  Future<void> _clearLegacySession() =>
      _secureStorage.delete(key: _sessionUserIdKey);

  String _messageForFirebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Choose a stronger password with at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'network-request-failed':
        return 'Check your internet connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a little and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled for BananaID.';
      case 'requires-recent-login':
        return 'Sign in again before changing your email address.';
      default:
        return 'Authentication failed. Please try again.';
    }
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

  bool _matchesPassword(String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;
    final digest = sha256.convert(utf8.encode('${parts.first}:$password'));
    return digest.toString() == parts.last;
  }
}
