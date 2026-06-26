import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user.dart';
import 'database_service.dart';

/// Handles all Firebase Authentication operations
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Current Firebase user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Current Firebase user
  User? get currentFirebaseUser => _auth.currentUser;

  // ─── Sign Up ──────────────────────────────────────────────────────────────

  /// Register a new user with email and password
  Future<AppUser> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user!;

      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }

      final appUser = AppUser(
        uid: user.uid,
        email: email,
        displayName: displayName,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(user.uid).set(appUser.toMap());
      await DatabaseService.cacheUser(appUser);

      return appUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ─── Sign In ──────────────────────────────────────────────────────────────

  /// Sign in with email and password
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user!;

      final doc = await _firestore.collection('users').doc(user.uid).get();

      late AppUser appUser;
      if (doc.exists) {
        appUser = AppUser.fromMap(doc.data()!);
      } else {
        appUser = AppUser(
          uid: user.uid,
          email: email,
          displayName: user.displayName,
          createdAt: DateTime.now(),
        );
        await _firestore.collection('users').doc(user.uid).set(appUser.toMap());
      }

      await DatabaseService.cacheUser(appUser);

      return appUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ─── Update Profile ───────────────────────────────────────────────────────

  /// Update the display name for the current user
  Future<AppUser> updateDisplayName(String displayName) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) throw 'No user signed in';

    // Update Firebase Auth profile
    await firebaseUser.updateDisplayName(displayName);

    // Update Firestore
    await _firestore.collection('users').doc(firebaseUser.uid).update({
      'displayName': displayName,
    });

    // Fetch updated user and re-cache
    final doc =
        await _firestore.collection('users').doc(firebaseUser.uid).get();
    final updatedUser = AppUser.fromMap(doc.data()!);
    await DatabaseService.cacheUser(updatedUser);

    return updatedUser;
  }

  // ─── Sign Out ─────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ─── Password Reset ───────────────────────────────────────────────────────

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ─── Get Current App User ─────────────────────────────────────────────────

  Future<AppUser?> getCurrentAppUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    final cachedUser = await DatabaseService.getCachedUser(firebaseUser.uid);
    if (cachedUser != null) return cachedUser;

    try {
      final doc =
          await _firestore.collection('users').doc(firebaseUser.uid).get();
      if (doc.exists) {
        final appUser = AppUser.fromMap(doc.data()!);
        await DatabaseService.cacheUser(appUser);
        return appUser;
      }
    } catch (_) {}

    return null;
  }

  // ─── Error Handling ───────────────────────────────────────────────────────

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password is too weak. Use at least 6 characters.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
