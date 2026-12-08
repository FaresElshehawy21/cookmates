import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';

/// Exposes the signed-in user + login/sign-up actions to the widget tree.
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    // Listen once; every login/logout automatically rebuilds the AuthGate.
    _sub = _service.authChanges.listen((u) {
      _user = u;
      _initializing = false;
      notifyListeners();
    });
  }

  final AuthService _service = AuthService();
  late final StreamSubscription<User?> _sub;

  User? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  User? get user => _user;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;

  /// Runs an auth action while showing a spinner and capturing errors.
  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _error = AuthService.friendlyError(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _service.signIn(email: email, password: password));

  Future<bool> signUp(String name, String email, String password) =>
      _run(() => _service.signUp(name: name, email: email, password: password));

  Future<bool> resetPassword(String email) => _run(() => _service.resetPassword(email));

  Future<void> signOut() => _service.signOut();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
