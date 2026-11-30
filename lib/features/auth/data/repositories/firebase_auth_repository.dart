import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      throw const AuthException(
        AuthFailureReason.invalidDisplayName,
        AuthMessages.invalidDisplayName,
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        AuthFailureReason.unauthenticated,
        AuthMessages.unauthenticated,
      );
    }
    try {
      await user.updateDisplayName(normalized);
      // authStateChanges no garantiza eventos cuando solo cambia el perfil.
      // Se devuelve un snapshot para que el Bloc lo publique explícitamente.
      return _requireUser(user).copyWith(displayName: normalized);
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      // El resultado visible no debe permitir enumerar cuentas existentes.
      if (error.code == 'user-not-found') return;
      throw mapFirebaseAuthException(error);
    }
  }

  AuthUser? _map(User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
        );

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(credential.user);
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(credential.user);
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  AuthUser _requireUser(User? user) =>
      _map(user) ??
      (throw const AuthException(
        AuthFailureReason.unknown,
        AuthMessages.unknown,
      ));

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }
}
