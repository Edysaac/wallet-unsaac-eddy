import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.repository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(
      (event, emit) => _authenticate(
        emit,
        () => repository.signIn(email: event.email, password: event.password),
      ),
    );
    on<AuthRegisterRequested>(
      (event, emit) => _authenticate(
        emit,
        () => repository.register(email: event.email, password: event.password),
      ),
    );
    on<AuthLogoutRequested>(_onLogout);
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthDisplayNameUpdateRequested>(_onDisplayNameUpdate);
  }

  final AuthRepository repository;
  bool _observing = false;
  bool _operating = false;

  Future<void> _onDisplayNameUpdate(
    AuthDisplayNameUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_operating || state is! AuthAuthenticated) return;
    final previous = state as AuthAuthenticated;
    if (event.name.trim().isEmpty) {
      emit(
        AuthAuthenticated(
          previous.user,
          message: AuthMessages.invalidDisplayName,
        ),
      );
      return;
    }
    _operating = true;
    emit(AuthAuthenticated(previous.user, isUpdatingProfile: true));
    try {
      final user = await repository.updateDisplayName(event.name.trim());
      if (!emit.isDone && repository.currentUser?.uid == previous.user.uid) {
        emit(AuthAuthenticated(user, message: AuthMessages.profileUpdated));
      }
    } on Exception catch (error) {
      if (!emit.isDone && repository.currentUser?.uid == previous.user.uid) {
        emit(
          AuthAuthenticated(
            previous.user,
            message: error is AuthException
                ? error.message
                : AuthMessages.unknown,
          ),
        );
      }
    } finally {
      _operating = false;
    }
  }

  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_operating || state is AuthLoading || state is AuthAuthenticated) {
      return;
    }
    _operating = true;
    emit(const AuthLoading());
    try {
      await repository.sendPasswordResetEmail(event.email.trim());
      if (!emit.isDone) {
        emit(
          const AuthUnauthenticated(message: AuthMessages.passwordResetSent),
        );
      }
    } on Exception catch (error) {
      if (!emit.isDone) {
        emit(
          AuthUnauthenticated(
            message: error is AuthException
                ? error.message
                : AuthMessages.unknown,
          ),
        );
      }
    } finally {
      _operating = false;
    }
  }

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    if (_observing) return;
    _observing = true;
    emit(const AuthLoading());
    try {
      await emit.forEach<AuthUser?>(
        repository.authStateChanges(),
        onData: (user) => user == null
            ? const AuthUnauthenticated()
            : AuthAuthenticated(user),
        onError: (error, _) => AuthUnauthenticated(
          message: error is AuthException
              ? error.message
              : AuthMessages.network,
        ),
      );
    } on Exception catch (error) {
      if (!emit.isDone) {
        emit(
          AuthUnauthenticated(
            message: error is AuthException
                ? error.message
                : AuthMessages.network,
          ),
        );
      }
    } finally {
      _observing = false;
    }
  }

  Future<void> _authenticate(
    Emitter<AuthState> emit,
    Future<AuthUser> Function() action,
  ) async {
    if (_operating || state is AuthLoading || state is AuthAuthenticated) {
      return;
    }
    _operating = true;
    emit(const AuthLoading());
    try {
      final user = await action();
      if (!emit.isDone) emit(AuthAuthenticated(user));
    } on Exception catch (error) {
      if (!emit.isDone) {
        emit(
          AuthUnauthenticated(
            message: error is AuthException
                ? error.message
                : AuthMessages.unknown,
          ),
        );
      }
    } finally {
      _operating = false;
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_operating || state is! AuthAuthenticated) return;
    final previous = state as AuthAuthenticated;
    _operating = true;
    emit(const AuthLoading());
    try {
      await repository.signOut();
      if (!emit.isDone) emit(const AuthUnauthenticated());
    } on Exception catch (error) {
      if (!emit.isDone) {
        emit(
          AuthAuthenticated(
            previous.user,
            message: error is AuthException
                ? error.message
                : AuthMessages.unknown,
          ),
        );
      }
    } finally {
      _operating = false;
    }
  }
}
