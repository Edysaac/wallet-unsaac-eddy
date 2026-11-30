import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  test('inicia en AuthInitial y compara estados por valor', () async {
    final bloc = AuthBloc(repository: repository);
    expect(bloc.state, const AuthInitial());
    expect(
      const AuthUnauthenticated(message: 'error'),
      const AuthUnauthenticated(message: 'error'),
    );
    expect(
      const AuthUnauthenticated(message: 'error'),
      isNot(const AuthUnauthenticated()),
    );
    expect(
      const AuthAuthenticated(testAuthUser),
      const AuthAuthenticated(testAuthUser),
    );
    expect(
      const AuthAuthenticated(testAuthUser, message: 'error'),
      isNot(const AuthAuthenticated(testAuthUser)),
    );
    await bloc.close();
  });

  blocTest<AuthBloc, AuthState>(
    'sin sesión emite Loading y Unauthenticated',
    build: () => AuthBloc(repository: repository),
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'restaura la sesión emitida por el repositorio',
    build: () {
      repository.changeUser(testAuthUser);
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(testAuthUser)],
  );

  blocTest<AuthBloc, AuthState>(
    'acceso correcto sin contraseñas en el estado',
    build: () => AuthBloc(repository: repository),
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'student@unsaac.edu.pe',
        password: 'secret123',
      ),
    ),
    expect: () => [const AuthLoading(), const AuthAuthenticated(testAuthUser)],
    verify: (_) {
      expect(repository.loginCalls, 1);
      expect(repository.lastPassword, 'secret123');
    },
  );

  blocTest<AuthBloc, AuthState>(
    'error de acceso conserva mensaje de dominio',
    build: () {
      repository.loginError = const AuthException(
        AuthFailureReason.invalidCredentials,
        AuthMessages.invalidCredentials,
      );
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'student@unsaac.edu.pe',
        password: 'incorrecta',
      ),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: AuthMessages.invalidCredentials),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'error inesperado no filtra detalles internos',
    build: () {
      repository.loginError = Exception('detalle privado');
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'student@unsaac.edu.pe',
        password: 'secret123',
      ),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: AuthMessages.unknown),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'registro emite el usuario nuevo',
    build: () => AuthBloc(repository: repository),
    act: (bloc) => bloc.add(
      const AuthRegisterRequested(
        email: 'new@unsaac.edu.pe',
        password: 'secret123',
      ),
    ),
    expect: () => [
      const AuthLoading(),
      isA<AuthAuthenticated>().having(
        (s) => s.user.email,
        'email',
        'new@unsaac.edu.pe',
      ),
    ],
    verify: (_) => expect(repository.registerCalls, 1),
  );

  blocTest<AuthBloc, AuthState>(
    'registro fallido informa correo duplicado',
    build: () {
      repository.registerError = const AuthException(
        AuthFailureReason.emailAlreadyInUse,
        AuthMessages.emailAlreadyInUse,
      );
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthRegisterRequested(
        email: 'student@unsaac.edu.pe',
        password: 'secret123',
      ),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: AuthMessages.emailAlreadyInUse),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'cierre correcto elimina la sesión',
    build: () => AuthBloc(repository: repository),
    seed: () => const AuthAuthenticated(testAuthUser),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(
        message: AuthMessages.signedOut,
        sessionEndReason: AuthSessionEndReason.signedOut,
      ),
    ],
    verify: (_) => expect(repository.logoutCalls, 1),
  );

  blocTest<AuthBloc, AuthState>(
    'cierre fallido conserva usuario y mensaje',
    build: () {
      repository.logoutError = const AuthException(
        AuthFailureReason.network,
        AuthMessages.network,
      );
      return AuthBloc(repository: repository);
    },
    seed: () => const AuthAuthenticated(testAuthUser),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [
      const AuthLoading(),
      AuthAuthenticated(
        testAuthUser,
        message: AuthMessages.logoutFailed(AuthMessages.network),
      ),
    ],
  );

  test('una sola suscripción, sigue cambios y la cancela al cerrar', () async {
    final bloc = AuthBloc(repository: repository)..add(const AuthStarted());
    await bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
    bloc.add(const AuthStarted());
    await Future<void>.delayed(Duration.zero);
    expect(repository.subscriptions, 1);
    final authenticated = bloc.stream.firstWhere((s) => s is AuthAuthenticated);
    repository.changeUser(testAuthUser);
    expect(await authenticated, const AuthAuthenticated(testAuthUser));
    await bloc.close();
    expect(repository.changes.hasListener, isFalse);
  });

  test('rechaza solicitudes duplicadas durante un acceso pendiente', () async {
    repository.pendingLogin = Completer<void>();
    final bloc = AuthBloc(repository: repository);
    const event = AuthLoginRequested(
      email: 'student@unsaac.edu.pe',
      password: 'secret123',
    );
    bloc.add(event);
    await bloc.stream.firstWhere((s) => s is AuthLoading);
    bloc.add(event);
    await Future<void>.delayed(Duration.zero);
    expect(repository.loginCalls, 1);
    final authenticated = bloc.stream.firstWhere((s) => s is AuthAuthenticated);
    repository.pendingLogin!.complete();
    await authenticated;
    await bloc.close();
  });

  blocTest<AuthBloc, AuthState>(
    'error del stream muestra mensaje estable',
    build: () => AuthBloc(repository: repository),
    act: (bloc) async {
      bloc.add(const AuthStarted());
      await bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
      repository.changes.addError(Exception('SDK interno'));
    },
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(),
      const AuthUnauthenticated(message: AuthMessages.network),
    ],
  );
}
