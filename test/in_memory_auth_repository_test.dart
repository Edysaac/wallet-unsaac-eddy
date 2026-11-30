import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';

void main() {
  late InMemoryAuthRepository repository;
  setUp(() => repository = InMemoryAuthRepository(latency: Duration.zero));
  tearDown(() => repository.dispose());

  test('emite estado inicial, acceso y cierre por el stream', () async {
    final emitted = expectLater(
      repository.authStateChanges(),
      emitsInOrder([
        null,
        isA<AuthUser>().having(
          (user) => user.email,
          'email',
          InMemoryAuthRepository.demoEmail,
        ),
        null,
      ]),
    );
    await repository.signIn(
      email: ' ESTUDIANTE@UNSAAC.EDU.PE ',
      password: InMemoryAuthRepository.demoPassword,
    );
    await Future<void>.delayed(Duration.zero);
    await repository.signOut();
    await emitted;
    expect(repository.currentUser, isNull);
  });

  test(
    'registro permite acceder de nuevo con el mismo uid y correo normalizado',
    () async {
      final registered = await repository.register(
        email: ' NEW@UNSAAC.EDU.PE ',
        password: 'secret123',
      );
      await repository.signOut();
      final signedIn = await repository.signIn(
        email: 'new@unsaac.edu.pe',
        password: 'secret123',
      );
      expect(signedIn, registered);
      expect(signedIn.email, 'new@unsaac.edu.pe');
    },
  );

  test(
    'correo inexistente y contraseña incorrecta dan el mismo error',
    () async {
      for (final email in [
        'nobody@unsaac.edu.pe',
        InMemoryAuthRepository.demoEmail,
      ]) {
        await expectLater(
          repository.signIn(email: email, password: 'incorrecta'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'mensaje',
              AuthMessages.invalidCredentials,
            ),
          ),
        );
      }
    },
  );

  test('rechaza duplicado, correo inválido y contraseña débil', () async {
    for (final entry in [
      (
        email: InMemoryAuthRepository.demoEmail,
        password: 'secret123',
        reason: AuthFailureReason.emailAlreadyInUse,
      ),
      (
        email: 'invalid',
        password: 'secret123',
        reason: AuthFailureReason.invalidEmail,
      ),
      (
        email: 'new@unsaac.edu.pe',
        password: '12345',
        reason: AuthFailureReason.weakPassword,
      ),
    ]) {
      await expectLater(
        repository.register(email: entry.email, password: entry.password),
        throwsA(
          isA<AuthException>().having((e) => e.reason, 'motivo', entry.reason),
        ),
      );
    }
    expect(repository.currentUser, isNull);
  });

  test('un repositorio nuevo no conserva cuentas ni sesión local', () async {
    await repository.register(
      email: 'new@unsaac.edu.pe',
      password: 'secret123',
    );
    final other = InMemoryAuthRepository(latency: Duration.zero);
    addTearDown(other.dispose);
    expect(other.currentUser, isNull);
    await expectLater(
      other.signIn(email: 'new@unsaac.edu.pe', password: 'secret123'),
      throwsA(isA<AuthException>()),
    );
  });
}
