import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/password_reset_dialog.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible, field;
import 'helpers/fake_auth_repository.dart';

class _FirebaseAuthStub extends Fake implements FirebaseAuth {
  FirebaseAuthException? failure;
  String? requestedEmail;

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    requestedEmail = email;
    if (failure != null) throw failure!;
  }
}

void main() {
  group('Bloc de recuperación sin Firebase', () {
    late FakeAuthRepository repository;
    setUp(() => repository = FakeAuthRepository());
    tearDown(() => repository.dispose());

    blocTest<AuthBloc, AuthState>(
      'éxito vuelve al login con confirmación genérica',
      build: () => AuthBloc(repository: repository),
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested(' student@unsaac.edu.pe ')),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.passwordResetSent),
      ],
      verify: (_) {
        expect(repository.resetEmail, 'student@unsaac.edu.pe');
        expect(repository.currentUser, isNull);
        expect(repository.loginCalls, 0);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'error de red conserva el mensaje estable',
      build: () {
        repository.resetError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );
        return AuthBloc(repository: repository);
      },
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested('student@unsaac.edu.pe')),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.network),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'error inesperado no revela detalles',
      build: () {
        repository.resetError = Exception('detalle interno');
        return AuthBloc(repository: repository);
      },
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested('student@unsaac.edu.pe')),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.unknown),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'no cambia una sesión autenticada',
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested('student@unsaac.edu.pe')),
      expect: () => <AuthState>[],
      verify: (_) => expect(repository.resetCalls, 0),
    );

    test('impide doble recuperación y acceso mientras espera', () async {
      repository.pendingReset = Completer<void>();
      final bloc = AuthBloc(repository: repository);
      const event = AuthPasswordResetRequested('student@unsaac.edu.pe');
      bloc.add(event);
      await bloc.stream.firstWhere((s) => s is AuthLoading);
      bloc.add(event);
      bloc.add(
        const AuthLoginRequested(
          email: 'student@unsaac.edu.pe',
          password: 'secret123',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(repository.resetCalls, 1);
      expect(repository.loginCalls, 0);
      final result = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
      repository.pendingReset!.complete();
      expect(
        await result,
        const AuthUnauthenticated(message: AuthMessages.passwordResetSent),
      );
      await bloc.close();
    });
  });

  group('Repositorio local', () {
    late InMemoryAuthRepository repository;
    setUp(() => repository = InMemoryAuthRepository(latency: Duration.zero));
    tearDown(() => repository.dispose());

    test('correo existente e inexistente tienen el mismo resultado', () async {
      for (final email in [
        InMemoryAuthRepository.demoEmail,
        'unknown@unsaac.edu.pe',
      ]) {
        await repository.sendPasswordResetEmail(email);
        expect(repository.currentUser, isNull);
      }
    });

    test('rechaza correo inválido', () async {
      await expectLater(
        repository.sendPasswordResetEmail('invalid'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.reason,
            'reason',
            AuthFailureReason.invalidEmail,
          ),
        ),
      );
    });

    test('simulación no cambia contraseña ni usuario', () async {
      final user = await repository.signIn(
        email: InMemoryAuthRepository.demoEmail,
        password: InMemoryAuthRepository.demoPassword,
      );
      await repository.sendPasswordResetEmail(user.email);
      expect(repository.currentUser, user);
      await repository.signOut();
      expect(
        await repository.signIn(
          email: user.email,
          password: InMemoryAuthRepository.demoPassword,
        ),
        user,
      );
    });
  });

  group('Adaptador Firebase con SDK falso, sin inicializar Firebase', () {
    test('delega el correo sin espacios exteriores', () async {
      final sdk = _FirebaseAuthStub();
      await FirebaseAuthRepository(
        auth: sdk,
      ).sendPasswordResetEmail(' student@unsaac.edu.pe ');
      expect(sdk.requestedEmail, 'student@unsaac.edu.pe');
    });

    test('user-not-found no revela que la cuenta no existe', () async {
      final sdk = _FirebaseAuthStub()
        ..failure = FirebaseAuthException(code: 'user-not-found');
      await FirebaseAuthRepository(
        auth: sdk,
      ).sendPasswordResetEmail('unknown@unsaac.edu.pe');
    });

    test('traduce el error de red', () async {
      final sdk = _FirebaseAuthStub()
        ..failure = FirebaseAuthException(
          code: 'network-request-failed',
          message: 'detalle interno',
        );
      await expectLater(
        FirebaseAuthRepository(
          auth: sdk,
        ).sendPasswordResetEmail('student@unsaac.edu.pe'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            AuthMessages.network,
          ),
        ),
      );
    });
  });

  group('Interfaz', () {
    late FakeAuthRepository repository;
    setUp(() => repository = FakeAuthRepository());
    tearDown(() => repository.dispose());

    testWidgets('valida correo sin enviar y permite cancelar', (tester) async {
      await openAuthApp(tester, repository);
      await tapVisible(tester, find.text('¿Olvidaste tu contraseña?'));
      await tapVisible(tester, find.text('Enviar enlace'));
      expect(find.text('Ingresa tu correo.'), findsOneWidget);
      final dialogField = find.descendant(
        of: find.byType(PasswordResetDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(dialogField, 'invalid');
      await tapVisible(tester, find.text('Enviar enlace'));
      expect(find.text('Ingresa un correo válido.'), findsOneWidget);
      expect(repository.resetCalls, 0);
      await tapVisible(tester, find.text('Cancelar'));
      expect(find.byType(PasswordResetDialog), findsNothing);
      expect(repository.resetCalls, 0);
    });

    testWidgets('precarga correo y confirma sin pedir contraseña', (
      tester,
    ) async {
      await openAuthApp(tester, repository);
      await tester.enterText(
        field('Correo electrónico'),
        'student@unsaac.edu.pe',
      );
      await tapVisible(tester, find.text('¿Olvidaste tu contraseña?'));
      final dialogField = find.descendant(
        of: find.byType(PasswordResetDialog),
        matching: find.byType(TextFormField),
      );
      expect(
        tester.widget<TextFormField>(dialogField).controller!.text,
        'student@unsaac.edu.pe',
      );
      await tapVisible(tester, find.text('Enviar enlace'));
      expect(find.text(AuthMessages.passwordResetSent), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Ingresa tu contraseña.'), findsNothing);
      expect(repository.resetEmail, 'student@unsaac.edu.pe');
      expect(repository.loginCalls, 0);
    });

    testWidgets('fallo muestra mensaje y conserva el login', (tester) async {
      repository.resetError = const AuthException(
        AuthFailureReason.network,
        AuthMessages.network,
      );
      await openAuthApp(tester, repository);
      await tester.enterText(
        field('Correo electrónico'),
        'student@unsaac.edu.pe',
      );
      await tapVisible(tester, find.text('¿Olvidaste tu contraseña?'));
      await tapVisible(tester, find.text('Enviar enlace'));
      expect(find.text(AuthMessages.network), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets(
      'solicitud pendiente bloquea botones y mantiene el formulario',
      (tester) async {
        repository.pendingReset = Completer<void>();
        await openAuthApp(tester, repository);
        await tester.enterText(
          field('Correo electrónico'),
          'student@unsaac.edu.pe',
        );
        await tapVisible(tester, find.text('¿Olvidaste tu contraseña?'));
        await tester.ensureVisible(find.text('Enviar enlace'));
        await tester.tap(find.text('Enviar enlace'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(LoginPage), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(TextButton, '¿Olvidaste tu contraseña?'),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        repository.pendingReset!.complete();
        await tester.pumpAndSettle();
        expect(find.text(AuthMessages.passwordResetSent), findsOneWidget);
      },
    );
  });
}
