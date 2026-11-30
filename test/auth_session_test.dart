import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_profile_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible;
import 'helpers/fake_auth_repository.dart';

const expired = AuthUnauthenticated(
  message: AuthMessages.sessionExpired,
  sessionEndReason: AuthSessionEndReason.expired,
);
const signedOut = AuthUnauthenticated(
  message: AuthMessages.signedOut,
  sessionEndReason: AuthSessionEndReason.signedOut,
);

void main() {
  group('Motivos de cierre y stream del Bloc', () {
    late FakeAuthRepository repository;
    late AuthBloc bloc;
    setUp(() {
      repository = FakeAuthRepository(user: testAuthUser);
      bloc = AuthBloc(repository: repository);
    });
    tearDown(() async {
      await bloc.close();
      await repository.dispose();
    });
    Future<void> start() async {
      bloc.add(const AuthStarted());
      await bloc.stream.firstWhere((s) => s is AuthAuthenticated);
    }

    test('el motivo participa en la igualdad por valor', () {
      expect(expired, isNot(signedOut));
      expect(
        const AuthUnauthenticated(
          message: 'm',
          sessionEndReason: AuthSessionEndReason.expired,
        ),
        isNot(
          const AuthUnauthenticated(
            message: 'm',
            sessionEndReason: AuthSessionEndReason.signedOut,
          ),
        ),
      );
    });

    test(
      'usuario seguido de null sin cierre solicitado es expiración',
      () async {
        await start();
        final next = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        repository.changeUser(null);
        expect(await next, expired);
        expect(repository.logoutCalls, 0);
      },
    );

    test('null inicial no es expiración', () async {
      repository.user = null;
      bloc.add(const AuthStarted());
      expect(
        await bloc.stream.firstWhere((s) => s is AuthUnauthenticated),
        const AuthUnauthenticated(),
      );
    });

    test(
      'cierre voluntario con stream no se confunde con expiración',
      () async {
        await start();
        final emitted = <AuthState>[];
        final subscription = bloc.stream.listen(emitted.add);
        final next = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        bloc.add(const AuthLogoutRequested());
        expect(await next, signedOut);
        await Future<void>.delayed(Duration.zero);
        expect(
          emitted.whereType<AuthUnauthenticated>().every(
            (s) => s.sessionEndReason == AuthSessionEndReason.signedOut,
          ),
          isTrue,
        );
        await subscription.cancel();
      },
    );

    test(
      'null tardío después de signOut conserva el motivo voluntario',
      () async {
        repository.emitLogoutChange = false;
        await start();
        final next = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        bloc.add(const AuthLogoutRequested());
        expect(await next, signedOut);
        repository.changeUser(null);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state, signedOut);
      },
    );

    test(
      'fallo de cierre conserva sesión con explicación específica',
      () async {
        repository.logoutError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );
        await start();
        final next = bloc.stream.firstWhere(
          (s) => s is AuthAuthenticated && s.message != null,
        );
        bloc.add(const AuthLogoutRequested());
        expect(
          await next,
          AuthAuthenticated(
            testAuthUser,
            message: AuthMessages.logoutFailed(AuthMessages.network),
          ),
        );
        expect(repository.currentUser, testAuthUser);
      },
    );

    test('null repetido no emite otra notificación de expiración', () async {
      await start();
      final emitted = <AuthState>[];
      final subscription = bloc.stream.listen(emitted.add);
      final next = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
      repository.changeUser(null);
      await next;
      repository.changeUser(null);
      repository.changeUser(null);
      await Future<void>.delayed(Duration.zero);
      expect(emitted.whereType<AuthUnauthenticated>(), [expired]);
      await subscription.cancel();
    });

    test(
      'un cierre que falla después de perder la sesión no restaura al usuario',
      () async {
        repository.loseSessionBeforeLogoutError = true;
        repository.logoutError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );
        await start();
        final next = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        bloc.add(const AuthLogoutRequested());
        expect(await next, expired);
        expect(repository.currentUser, isNull);
      },
    );

    test(
      'error de conexión del stream no se trata como sesión expirada',
      () async {
        await start();
        final next = bloc.stream.firstWhere(
          (s) => s is AuthAuthenticated && s.message != null,
        );
        repository.changes.addError(Exception('sin red'));
        expect(
          await next,
          const AuthAuthenticated(testAuthUser, message: AuthMessages.network),
        );
      },
    );

    test(
      'un nuevo acceso después de expirar limpia el motivo y el mensaje',
      () async {
        await start();
        final loss = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        repository.changeUser(null);
        await loss;
        final next = bloc.stream.firstWhere((s) => s is AuthAuthenticated);
        bloc.add(
          const AuthLoginRequested(
            email: 'student@unsaac.edu.pe',
            password: 'secret123',
          ),
        );
        expect(await next, const AuthAuthenticated(testAuthUser));
      },
    );

    test(
      'confirmar el mensaje vuelve al estado de acceso sin autenticar',
      () async {
        await start();
        final loss = bloc.stream.firstWhere((s) => s is AuthUnauthenticated);
        repository.changeUser(null);
        await loss;
        final next = bloc.stream.firstWhere(
          (s) => s == const AuthUnauthenticated(),
        );
        bloc.add(const AuthSessionMessageDismissed());
        expect(await next, const AuthUnauthenticated());
        expect(repository.loginCalls, 0);
      },
    );
  });

  group('Interfaz de sesión', () {
    late FakeAuthRepository repository;
    setUp(() => repository = FakeAuthRepository(user: testAuthUser));
    tearDown(() => repository.dispose());

    testWidgets('expiración muestra login y acción para volver a acceder', (
      tester,
    ) async {
      await openAuthApp(tester, repository);
      repository.changeUser(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(WalletHomePage), findsNothing);
      expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
      await tapVisible(tester, find.text('Volver a iniciar sesión'));
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(AuthMessages.sessionExpired), findsNothing);
      expect(repository.loginCalls, 0);
    });

    testWidgets(
      'cierre voluntario muestra confirmación sin acción de expiración',
      (tester) async {
        await openAuthApp(tester, repository);
        await tapVisible(tester, find.byTooltip('Opciones del historial'));
        await tapVisible(tester, find.text('Cerrar sesión'));
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Cerrar sesión'),
        );
        expect(find.text(AuthMessages.signedOut), findsOneWidget);
        expect(find.text('Volver a iniciar sesión'), findsNothing);
        expect(find.byType(LoginPage), findsOneWidget);
      },
    );

    testWidgets('fallo de cierre mantiene billetera y explica el fallo', (
      tester,
    ) async {
      repository.logoutError = const AuthException(
        AuthFailureReason.network,
        AuthMessages.network,
      );
      await openAuthApp(tester, repository);
      await tapVisible(tester, find.byTooltip('Opciones del historial'));
      await tapVisible(tester, find.text('Cerrar sesión'));
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Cerrar sesión'),
      );
      expect(
        find.text(AuthMessages.logoutFailed(AuthMessages.network)),
        findsOneWidget,
      );
      expect(find.byType(WalletHomePage), findsOneWidget);
      expect(find.text('Volver a iniciar sesión'), findsNothing);
    });

    testWidgets(
      'repetir null después de cerrar el aviso no lo vuelve a mostrar',
      (tester) async {
        await openAuthApp(tester, repository);
        repository.changeUser(null);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Volver a iniciar sesión'));
        repository.changeUser(null);
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(LoginPage), findsOneWidget);
      },
    );

    testWidgets(
      'expiración con el perfil abierto cierra el diálogo protegido',
      (tester) async {
        await openAuthApp(tester, repository);
        await tapVisible(tester, find.byTooltip('Opciones del historial'));
        await tapVisible(tester, find.text('Editar perfil'));
        expect(find.byType(EditProfileDialog), findsOneWidget);
        repository.changeUser(null);
        await tester.pumpAndSettle();
        expect(find.byType(EditProfileDialog), findsNothing);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.text('Volver a iniciar sesión'), findsOneWidget);
      },
    );
  });

  group('Demostración local', () {
    test('el temporizador emite pérdida de sesión sin signOut', () async {
      final repository = InMemoryAuthRepository(
        latency: Duration.zero,
        sessionDuration: const Duration(milliseconds: 10),
      );
      addTearDown(repository.dispose);
      final emitted = expectLater(
        repository.authStateChanges(),
        emitsInOrder([null, isA<AuthUser>(), null]),
      );
      await repository.signIn(
        email: InMemoryAuthRepository.demoEmail,
        password: InMemoryAuthRepository.demoPassword,
      );
      await emitted;
      expect(repository.currentUser, isNull);
    });

    test(
      'modo de fallo de cierre conserva usuario y permite reintentar',
      () async {
        final repository = InMemoryAuthRepository(
          latency: Duration.zero,
          failFirstSignOut: true,
        );
        addTearDown(repository.dispose);
        final user = await repository.signIn(
          email: InMemoryAuthRepository.demoEmail,
          password: InMemoryAuthRepository.demoPassword,
        );
        await expectLater(repository.signOut(), throwsA(isA<AuthException>()));
        expect(repository.currentUser, user);
        await repository.signOut();
        expect(repository.currentUser, isNull);
      },
    );

    test(
      'expirar dos veces no modifica cuentas y permite volver a acceder',
      () async {
        final repository = InMemoryAuthRepository(latency: Duration.zero);
        addTearDown(repository.dispose);
        final user = await repository.signIn(
          email: InMemoryAuthRepository.demoEmail,
          password: InMemoryAuthRepository.demoPassword,
        );
        repository.expireSession();
        repository.expireSession();
        expect(repository.currentUser, isNull);
        expect(
          await repository.signIn(
            email: user.email,
            password: InMemoryAuthRepository.demoPassword,
          ),
          user,
        );
      },
    );
  });
}
