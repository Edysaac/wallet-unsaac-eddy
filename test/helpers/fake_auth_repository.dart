import 'dart:async';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

const testAuthUser = AuthUser(uid: 'student-1', email: 'student@unsaac.edu.pe');

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user});
  AuthUser? user;
  final changes = StreamController<AuthUser?>.broadcast();
  Exception? loginError;
  Exception? registerError;
  Exception? logoutError;
  Exception? resetError;
  Exception? profileError;
  Completer<void>? pendingProfile;
  int profileCalls = 0;
  String? profileName;
  bool emitProfileChanges = false;
  Completer<void>? pendingReset;
  int resetCalls = 0;
  String? resetEmail;
  Completer<void>? pendingLogin;
  int loginCalls = 0;
  int registerCalls = 0;
  int logoutCalls = 0;
  bool emitLogoutChange = true;
  bool loseSessionBeforeLogoutError = false;
  int subscriptions = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  AuthUser? get currentUser => user;
  @override
  Stream<AuthUser?> authStateChanges() => Stream<AuthUser?>.multi((controller) {
    subscriptions++;
    final subscription = changes.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.add(user);
    controller.onCancel = subscription.cancel;
  });

  void changeUser(AuthUser? newUser) {
    user = newUser;
    changes.add(newUser);
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
    if (pendingLogin != null) await pendingLogin!.future;
    if (loginError != null) throw loginError!;
    changeUser(testAuthUser);
    return testAuthUser;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    registerCalls++;
    lastEmail = email;
    lastPassword = password;
    if (registerError != null) throw registerError!;
    final user = AuthUser(uid: 'registered-1', email: email);
    changeUser(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    logoutCalls++;
    if (loseSessionBeforeLogoutError) {
      changeUser(null);
      await Future<void>.delayed(Duration.zero);
    }
    if (logoutError != null) throw logoutError!;
    if (emitLogoutChange) {
      changeUser(null);
    } else {
      user = null;
    }
  }

  Future<void> dispose() => changes.close();

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    profileCalls++;
    profileName = name;
    if (pendingProfile != null) await pendingProfile!.future;
    if (profileError != null) throw profileError!;
    final updated = user!.copyWith(displayName: name.trim());
    user = updated;
    if (emitProfileChanges) changes.add(updated);
    return updated;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetCalls++;
    resetEmail = email;
    if (pendingReset != null) await pendingReset!.future;
    if (resetError != null) throw resetError!;
  }
}
