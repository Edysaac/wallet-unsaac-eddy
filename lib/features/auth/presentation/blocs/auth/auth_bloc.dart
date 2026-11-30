import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.repository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSessionMessageDismissed>((_, emit) {
      if (state is AuthUnauthenticated) emit(const AuthUnauthenticated());
    });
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
  bool _voluntaryLogout = false;
  bool _logoutLostSession = false;
  AuthUser? _lastUser;

  AuthState _stateForUser(AuthUser? user) {
    if (user != null) {
      _lastUser = user;
      final current = state;
      if (current is AuthAuthenticated && current.user == user) return current;
      return AuthAuthenticated(
        user,
        isUpdatingProfile:
            current is AuthAuthenticated && current.isUpdatingProfile,
      );
    }
    final hadSession = _lastUser != null;
    _lastUser = null;
    if (_voluntaryLogout) {
      // Esperar el resultado de signOut antes de atribuir el motivo.
      _logoutLostSession = true;
      return const AuthLoading();
    }
    if (hadSession) {
      return const AuthUnauthenticated(
        message: AuthMessages.sessionExpired,
        sessionEndReason: AuthSessionEndReason.expired,
      );
    }
    // Algunos streams repiten null; no borrar ni volver a notificar el motivo.
    final current = state;
    if (current is AuthUnauthenticated && current.sessionEndReason != null) {
      return current;
    }
    return const AuthUnauthenticated();
  }

  AuthState _stateForStreamError(Object error) {
    final message = error is AuthException
        ? error.message
        : AuthMessages.network;
    final user = _lastUser;
    // Un fallo de conexión no demuestra que se haya perdido la sesión.
    return user == null
        ? AuthUnauthenticated(message: message)
        : AuthAuthenticated(user, message: message);
  }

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
        _lastUser = user;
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
    _lastUser ??= repository.currentUser;
    emit(const AuthLoading());
    try {
      await emit.forEach<AuthUser?>(
        repository.authStateChanges(),
        onData: _stateForUser,
        onError: (error, _) => _stateForStreamError(error),
      );
    } on Exception catch (error) {
      if (!emit.isDone) {
        emit(_stateForStreamError(error));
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
      if (!emit.isDone && repository.currentUser?.uid == user.uid) {
        _lastUser = user;
        emit(AuthAuthenticated(user));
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

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_operating || state is! AuthAuthenticated) return;
    final previous = state as AuthAuthenticated;
    _operating = true;
    _voluntaryLogout = true;
    _logoutLostSession = false;
    _lastUser = previous.user;
    emit(const AuthLoading());
    try {
      await repository.signOut();
      _lastUser = null;
      if (!emit.isDone) {
        emit(
          const AuthUnauthenticated(
            message: AuthMessages.signedOut,
            sessionEndReason: AuthSessionEndReason.signedOut,
          ),
        );
      }
    } on Exception catch (error) {
      if (!emit.isDone) {
        if (_logoutLostSession) {
          // Ya llegó null: no restaurar una sesión que el repositorio perdió.
          _lastUser = null;
          emit(
            const AuthUnauthenticated(
              message: AuthMessages.sessionExpired,
              sessionEndReason: AuthSessionEndReason.expired,
            ),
          );
        } else {
          _lastUser = previous.user;
          emit(
            AuthAuthenticated(
              previous.user,
              message: AuthMessages.logoutFailed(
                error is AuthException ? error.message : AuthMessages.unknown,
              ),
            ),
          );
        }
      }
    } finally {
      _voluntaryLogout = false;
      _logoutLostSession = false;
      _operating = false;
    }
  }
}
