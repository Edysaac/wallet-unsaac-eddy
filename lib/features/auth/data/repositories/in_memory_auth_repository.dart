import 'dart:async';

import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

/// Demostración académica: cuentas y contraseñas solo en memoria, sin persistencia.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({
    this.latency = const Duration(milliseconds: 350),
    this.sessionDuration,
    this.failFirstSignOut = false,
  }) {
    _accounts[demoEmail] = (
      user: const AuthUser(uid: 'demo-student', email: demoEmail),
      password: demoPassword,
    );
  }

  static const demoEmail = 'estudiante@unsaac.edu.pe';
  static const demoPassword = 'wallet123';
  final Duration latency;
  final Duration? sessionDuration;
  final bool failFirstSignOut;
  Timer? _sessionTimer;
  bool _signOutFailed = false;
  final _changes = StreamController<AuthUser?>.broadcast();
  final _accounts = <String, ({AuthUser user, String password})>{};
  AuthUser? _user;
  int _nextId = 0;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() => Stream<AuthUser?>.multi((controller) {
    final subscription = _changes.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.add(_user);
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(latency);
    final account = _accounts[_normalize(email)];
    if (account == null || account.password != password) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        AuthMessages.invalidCredentials,
      );
    }
    _user = account.user;
    _changes.add(_user);
    _startSessionTimer();
    return account.user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(latency);
    final normalized = _normalize(email);
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalized)) {
      throw const AuthException(
        AuthFailureReason.invalidEmail,
        AuthMessages.invalidEmail,
      );
    }
    if (password.length < 6) {
      throw const AuthException(
        AuthFailureReason.weakPassword,
        AuthMessages.weakPassword,
      );
    }
    if (_accounts.containsKey(normalized)) {
      throw const AuthException(
        AuthFailureReason.emailAlreadyInUse,
        AuthMessages.emailAlreadyInUse,
      );
    }
    final user = AuthUser(uid: 'local-${++_nextId}', email: normalized);
    _accounts[normalized] = (user: user, password: password);
    _user = user;
    _changes.add(user);
    _startSessionTimer();
    return user;
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(latency);
    if (failFirstSignOut && !_signOutFailed) {
      _signOutFailed = true;
      throw const AuthException(
        AuthFailureReason.network,
        AuthMessages.network,
      );
    }
    _sessionTimer?.cancel();
    _user = null;
    _changes.add(null);
  }

  String _normalize(String email) => email.trim().toLowerCase();

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    await Future<void>.delayed(latency);
    final normalized = name.trim();
    if (normalized.isEmpty) {
      throw const AuthException(
        AuthFailureReason.invalidDisplayName,
        AuthMessages.invalidDisplayName,
      );
    }
    final user = _user;
    if (user == null) {
      throw const AuthException(
        AuthFailureReason.unauthenticated,
        AuthMessages.unauthenticated,
      );
    }
    final account = _accounts[user.email]!;
    final updated = user.copyWith(displayName: normalized);
    _accounts[user.email] = (user: updated, password: account.password);
    _user = updated;
    _changes.add(updated);
    return updated;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(latency);
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_normalize(email))) {
      throw const AuthException(
        AuthFailureReason.invalidEmail,
        AuthMessages.invalidEmail,
      );
    }
    // Simula el envío sin consultar cuentas ni cambiar contraseñas o sesión.
    // El modo local no envía correos reales.
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    final duration = sessionDuration;
    if (duration != null) _sessionTimer = Timer(duration, expireSession);
  }

  /// Solo para demostración local: pérdida de sesión sin cierre voluntario.
  void expireSession() {
    _sessionTimer?.cancel();
    if (_user == null) return;
    _user = null;
    _changes.add(null);
  }

  Future<void> dispose() {
    _sessionTimer?.cancel();
    return _changes.close();
  }
}
