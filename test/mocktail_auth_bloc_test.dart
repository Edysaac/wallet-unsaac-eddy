import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  const user = AuthUser(uid: 'mock-s9', email: 'demo@example.test');
  const login = AuthLoginRequested(
    email: 'demo@example.test',
    password: 'demo-only-test',
  );
  setUp(() => repository = MockAuthRepository());
  blocTest<AuthBloc, AuthState>(
    'mocktail: login correcto y una llamada al contrato',
    build: () {
      when(
        () => repository.signIn(email: login.email, password: login.password),
      ).thenAnswer((_) async => user);
      when(() => repository.currentUser).thenReturn(user);
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(login),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
    verify: (_) {
      verify(
        () => repository.signIn(email: login.email, password: login.password),
      ).called(1);
      verifyNever(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    },
  );
  blocTest<AuthBloc, AuthState>(
    'mocktail: credenciales rechazadas conservan mensaje seguro',
    build: () {
      when(
        () => repository.signIn(email: login.email, password: login.password),
      ).thenThrow(
        const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      );
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(login),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: AuthMessages.invalidCredentials),
    ],
    verify: (_) => verify(
      () => repository.signIn(email: login.email, password: login.password),
    ).called(1),
  );
  blocTest<AuthBloc, AuthState>(
    'mocktail: restaura sesión desde stream sin iniciar login',
    build: () {
      when(() => repository.currentUser).thenReturn(user);
      when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => Stream.value(user));
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
    verify: (_) {
      verify(() => repository.authStateChanges()).called(1);
      verifyNever(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    },
  );
  blocTest<AuthBloc, AuthState>(
    'mocktail: cierre voluntario no se confunde con expiración',
    build: () {
      when(() => repository.signOut()).thenAnswer((_) async {});
      return AuthBloc(repository: repository);
    },
    seed: () => const AuthAuthenticated(user),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(
        message: AuthMessages.signedOut,
        sessionEndReason: AuthSessionEndReason.signedOut,
      ),
    ],
    verify: (_) => verify(() => repository.signOut()).called(1),
  );
}
