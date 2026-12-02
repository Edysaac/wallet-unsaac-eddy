import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_profile_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible;
import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository(user: testAuthUser));
  tearDown(() => repository.dispose());

  Future<GoRouter> openProfile(WidgetTester tester) async {
    await openAuthApp(tester, repository);
    final router = GoRouter.of(tester.element(find.byType(WalletHomePage)));
    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/profile');
    expect(find.byType(ProfilePage), findsOneWidget);
    return router;
  }

  testWidgets('null desde perfil redirige a login y comunica expiración', (
    tester,
  ) async {
    final router = await openProfile(tester);
    repository.changeUser(null);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
    expect(find.text(AuthMessages.signedOut), findsNothing);
    expect(repository.logoutCalls, 0);
    await tapVisible(tester, find.text('Volver a iniciar sesión'));
    expect(find.text(AuthMessages.sessionExpired), findsNothing);
    repository.changeUser(null);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    router.go('/profile');
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('logout desde perfil comunica cierre voluntario sin expiración', (
    tester,
  ) async {
    final router = await openProfile(tester);
    await tapVisible(tester, find.text('Cerrar sesión'));
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(find.text(AuthMessages.signedOut), findsOneWidget);
    expect(find.text(AuthMessages.sessionExpired), findsNothing);
    expect(find.text('Volver a iniciar sesión'), findsNothing);
    expect(repository.logoutCalls, 1);
  });

  testWidgets(
    'expiración desde perfil cierra la edición y bloquea el regreso',
    (tester) async {
      final router = await openProfile(tester);
      await tapVisible(tester, find.text('Editar perfil'));
      expect(find.byType(EditProfileDialog), findsOneWidget);
      repository.changeUser(null);
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileDialog), findsNothing);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
    },
  );
}
