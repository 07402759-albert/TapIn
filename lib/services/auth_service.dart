import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

/// A failure the user can understand, with the raw cause kept for the log.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthFailure($code): $message';
}

/// Everything that talks to Firebase Authentication, plus the `users` profile
/// document that carries the role.
///
/// Screens never call Firebase directly; they go through
/// `AuthState`, which calls this service.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(AppConstants.usersCollection).doc(uid);

  /// Signs in and returns the profile with the role attached.
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure(
            'Sign-in did not return a user. Please try again.');
      }
      return await loadProfile(user.uid);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error), code: error.code);
    }
  }

  /// Creates the account, then the `users/{uid}` document it belongs to.
  ///
  /// The two steps are not atomic: if the profile write fails the account
  /// exists without a role, so [loadProfile] treats a missing profile as a
  /// problem the user must be told about rather than silently guessing a role.
  Future<AppUser> register({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? studentNumber,
  }) async {
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
              email: email.trim(), password: password);
      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure(
            'Registration did not return a user. Please try again.');
      }

      final AppUser profile = AppUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        name: name.trim(),
        role: role,
        studentNumber:
            role == UserRole.student ? (studentNumber ?? '').trim() : null,
      );

      try {
        await _userDoc(user.uid).set(profile.toMap());
      } on FirebaseException catch (error) {
        // Without a profile the account has no role and could never sign in
        // properly, so undo it and let the person register again.
        try {
          await user.delete();
        } on FirebaseAuthException {
          await _auth.signOut();
        }
        throw AuthFailure(_dataMessageFor(error), code: error.code);
      }

      try {
        await user.updateDisplayName(profile.name);
      } on FirebaseAuthException {
        // Cosmetic only: the app reads the name from the profile document.
      }

      return profile;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error), code: error.code);
    }
  }

  /// Reads `users/{uid}`.
  ///
  /// Retries twice briefly: a document written right after
  /// createUserWithEmailAndPassword can take a moment to become readable.
  Future<AppUser> loadProfile(String uid) async {
    for (int attempt = 0; attempt < 3; attempt++) {
      final DocumentSnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await _userDoc(uid).get();
      } on FirebaseException catch (error) {
        throw AuthFailure(_dataMessageFor(error), code: error.code);
      }
      final Map<String, dynamic>? data = snapshot.data();
      if (data != null) {
        return AppUser.fromMap(uid, data);
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    throw const AuthFailure(
      'Your account has no profile yet. Try signing out and registering again.',
      code: 'profile-missing',
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error), code: error.code);
    }
  }

  String _dataMessageFor(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Your profile could not be read or saved. Check that the '
            'Firestore rules are deployed.';
      case 'unavailable':
        return 'No connection to the server. Check your internet and try again.';
      default:
        return 'Your profile could not be loaded. Please try again.';
    }
  }

  String _messageFor(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'That email already has an account. Sign in instead.';
      case 'weak-password':
        return 'Choose a stronger password (at least '
            '${AppConstants.minPasswordLength} characters).';
      case 'too-many-requests':
        return 'Too many attempts. Wait a minute, then try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in the Firebase console.';
      default:
        return error.message ?? 'Something went wrong. Please try again.';
    }
  }
}
