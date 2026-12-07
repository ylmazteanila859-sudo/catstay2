import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models.dart';
import 'session_service.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static Stream<User?> get authChanges => _auth.authStateChanges();

  static Stream<AppUser?> userStream(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? AppUser.fromDoc(d) : null);

  static Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  static Future<void> restoreMissingProfile(
    User user, {
    required String role,
  }) async {
    if (role != 'student' && role != 'owner') {
      throw ArgumentError.value(role, 'role', 'Must be student or owner.');
    }

    final ref = _db.collection('users').doc(user.uid);
    await _db.runTransaction((transaction) async {
      final profile = await transaction.get(ref);
      if (profile.exists) return;

      final email = user.email ?? '';
      final displayName = user.displayName?.trim();
      transaction.set(ref, {
        'name': displayName == null || displayName.isEmpty
            ? email.split('@').first
            : displayName,
        'email': email,
        'role': role,
        'status': 'active',
        'approved': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// [role] is 'student' or 'owner'. Admins are created manually (see README).
  static Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw StateError('Firebase did not return the newly created account.');
    }

    try {
      await user.updateDisplayName(name.trim());
      await _db.collection('users').doc(user.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'role': role,
        'status': 'active',
        'approved': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      try {
        await user.delete();
      } catch (cleanupError) {
        await _auth.signOut();
        throw StateError(
          'Account setup failed ($error), and the new sign-in account could '
          'not be removed automatically ($cleanupError). Contact support.',
        );
      }
      rethrow;
    }
  }

  static Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  static Future<void> signOut() async {
    await SessionService.clear();
    await _auth.signOut();
  }
}
