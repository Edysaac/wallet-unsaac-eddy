import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_auth_repository.dart';

Future<void> openAuthApp(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: ThemePreferences(await SharedPreferences.getInstance()),
      authRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterCredentials(WidgetTester tester) async {
  await tester.enterText(field('Correo electrónico'), 'student@unsaac.edu.pe');
  await tester.enterText(field('Contraseña'), 'secret123');
}

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  testWidgets(
    'sin sesión solo muestra acceso; formulario vacío no llama al repositorio',
    (tester) async {
      await openAuthApp(tester, repository);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(WalletHomePage), findsNothing);
      await tapVisible(tester, find.text('Ingresar'));
      expect(find.text('Ingresa tu correo.'), findsOneWidget);
      expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
      expect(repository.loginCalls, 0);
    },
  );

  testWidgets('acceso válido abre billetera con el correo', (tester) async {
    await openAuthApp(tester, repository);
    await enterCredentials(tester);
    await tapVisible(tester, find.text('Ingresar'));
    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(find.text('student@unsaac.edu.pe'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('fallo mantiene formulario y muestra un solo SnackBar', (
    tester,
  ) async {
    repository.loginError = const AuthException(
      AuthFailureReason.invalidCredentials,
      AuthMessages.invalidCredentials,
    );
    await openAuthApp(tester, repository);
    await enterCredentials(tester);
    await tapVisible(tester, find.text('Ingresar'));
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(AuthMessages.invalidCredentials), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(field('Correo electrónico'))
          .controller!
          .text,
      'student@unsaac.edu.pe',
    );
    expect(find.byType(WalletHomePage), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('durante carga conserva formulario y bloquea doble envío', (
    tester,
  ) async {
    repository.pendingLogin = Completer<void>();
    await openAuthApp(tester, repository);
    await enterCredentials(tester);
    final pageState = tester.state(find.byType(LoginPage));
    await tester.ensureVisible(find.text('Ingresar'));
    await tester.tap(find.text('Ingresar'));
    await tester.pump();
    expect(tester.state(find.byType(LoginPage)), same(pageState));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextFormField>(field('Correo electrónico'))
          .controller!
          .text,
      'student@unsaac.edu.pe',
    );
    expect(repository.loginCalls, 1);
    repository.pendingLogin!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(WalletHomePage), findsOneWidget);
  });

  testWidgets(
    'registro exige confirmación y coincidencia sin enviar datos inválidos',
    (tester) async {
      await openAuthApp(tester, repository);
      await tapVisible(tester, find.text('Crear cuenta'));
      await enterCredentials(tester);
      await tapVisible(tester, find.text('Registrarme'));
      expect(find.text('Confirma tu contraseña.'), findsOneWidget);
      await tester.enterText(field('Confirmar contraseña'), 'different');
      await tapVisible(tester, find.text('Registrarme'));
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(repository.registerCalls, 0);
    },
  );

  testWidgets('registro válido cierra su ruta y abre billetera', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    await tapVisible(tester, find.text('Crear cuenta'));
    await enterCredentials(tester);
    await tester.enterText(field('Confirmar contraseña'), 'secret123');
    await tapVisible(tester, find.text('Registrarme'));
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(repository.registerCalls, 1);
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('registro fallido conserva la ruta y muestra mensaje', (
    tester,
  ) async {
    repository.registerError = const AuthException(
      AuthFailureReason.emailAlreadyInUse,
      AuthMessages.emailAlreadyInUse,
    );
    await openAuthApp(tester, repository);
    await tapVisible(tester, find.text('Crear cuenta'));
    await enterCredentials(tester);
    await tester.enterText(field('Confirmar contraseña'), 'secret123');
    await tapVisible(tester, find.text('Registrarme'));
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(find.text(AuthMessages.emailAlreadyInUse), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);
  });

  testWidgets(
    'sesión restaurada abre billetera; cancelar cierre conserva usuario',
    (tester) async {
      repository.changeUser(testAuthUser);
      await openAuthApp(tester, repository);
      expect(find.byType(WalletHomePage), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Opciones del historial'));
      await tapVisible(tester, find.text('Cerrar sesión'));
      await tapVisible(tester, find.text('Cancelar'));
      expect(repository.logoutCalls, 0);
      expect(find.byType(WalletHomePage), findsOneWidget);
    },
  );

  testWidgets('confirmar cierre vuelve al acceso', (tester) async {
    repository.changeUser(testAuthUser);
    await openAuthApp(tester, repository);
    await tapVisible(tester, find.byTooltip('Opciones del historial'));
    await tapVisible(tester, find.text('Cerrar sesión'));
    await tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Cerrar sesión'),
    );
    expect(repository.logoutCalls, 1);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);
  });

  testWidgets('cierre fallido conserva billetera y muestra mensaje', (
    tester,
  ) async {
    repository.changeUser(testAuthUser);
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
    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(
      find.text(AuthMessages.logoutFailed(AuthMessages.network)),
      findsOneWidget,
    );
    expect(repository.currentUser, testAuthUser);
  });
}
