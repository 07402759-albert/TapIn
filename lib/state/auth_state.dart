import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  /// Firebase has not told us yet whether someone is signed in.
  unknown,
  signedOut,
  signedIn,

  /// Signed in, but the profile document is missing or unreadable.
  profileProblem,
}

/// The app's session state: who is signed in, with which role.
///
/// Screens read `status` and `user` from here; they never hold a
/// `FirebaseAuth` reference themselves.
class AuthState extends ChangeNotifier {
  AuthState({AuthService? service}) : _service = service ?? AuthService() {
    _subscription = _service.authStateChanges.listen(_onAuthChanged);
  }

  final AuthService _service;
  StreamSubscription<User?>? _subscription;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  String? _error;
  bool _busy = false;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  String? get error => _error;
  bool get busy => _busy;

  /// Bumped by every auth event and every explicit action, so a profile load
  /// that finishes late cannot overwrite a newer outcome.
  int _generation = 0;

  Future<void> _onAuthChanged(User? firebaseUser) async {
    // signIn/register trigger this listener mid-flight, before the profile is
    // readable; they set the final state themselves.
    if (_busy) {
      return;
    }
    final int generation = ++_generation;
    if (firebaseUser == null) {
      _user = null;
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    try {
      final AppUser profile = await _service.loadProfile(firebaseUser.uid);
      if (generation != _generation) {
        return;
      }
      _user = profile;
      _error = null;
      _status = AuthStatus.signedIn;
    } on AuthFailure catch (failure) {
      if (generation != _generation) {
        return;
      }
      _user = null;
      _error = failure.message;
      _status = AuthStatus.profileProblem;
    }
    notifyListeners();
  }

  /// After a failed sign-in or registration: if Firebase still holds a user,
  /// the password was right but the profile is unusable, so show the screen
  /// that offers a sign-out instead of a login form that would fail again.
  void _settleAfterFailure(AuthFailure failure) {
    _error = failure.message;
    _user = null;
    _status = _service.currentUser == null
        ? AuthStatus.signedOut
        : AuthStatus.profileProblem;
  }

  Future<bool> signIn({required String email, required String password}) async {
    _busy = true;
    _generation++;
    _error = null;
    notifyListeners();
    try {
      _user = await _service.signIn(email: email, password: password);
      _status = AuthStatus.signedIn;
      return true;
    } on AuthFailure catch (failure) {
      _settleAfterFailure(failure);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? studentNumber,
  }) async {
    _busy = true;
    _generation++;
    _error = null;
    notifyListeners();
    try {
      _user = await _service.register(
        email: email,
        password: password,
        name: name,
        role: role,
        studentNumber: studentNumber,
      );
      _status = AuthStatus.signedIn;
      return true;
    } on AuthFailure catch (failure) {
      _settleAfterFailure(failure);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _busy = true;
    _generation++;
    notifyListeners();
    try {
      await _service.signOut();
      _user = null;
      _status = AuthStatus.signedOut;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Used by the sign-in screen to hide an old error when the user starts
  /// typing again.
  void clearError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
