import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/router/route_error_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible;
import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());
  GoRouter router(WidgetTester tester, Type page) =>
      GoRouter.of(tester.element(find.byType(page)));

  testWidgets('sin sesión /home redirige a /login y protege las otras rutas', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    final navigation = router(tester, LoginPage);
    for (final path in [
      AppRoutes.home,
      AppRoutes.profile,
      '/movement/tx-001',
    ]) {
      navigation.go(path);
      await tester.pumpAndSettle();
      expect(
        navigation.routeInformationProvider.value.uri.path,
        AppRoutes.login,
      );
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(WalletHomePage), findsNothing);
    }
  });

  testWidgets('con sesión /login y /register redirigen a /home', (
    tester,
  ) async {
    repository.user = testAuthUser;
    await openAuthApp(tester, repository);
    final navigation = router(tester, WalletHomePage);
    for (final path in [AppRoutes.login, AppRoutes.register]) {
      navigation.go(path);
      await tester.pumpAndSettle();
      expect(
        navigation.routeInformationProvider.value.uri.path,
        AppRoutes.home,
      );
      expect(find.byType(WalletHomePage), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    final profileContext = tester.element(find.byType(ProfilePage));
    profileContext.read<ThemeCubit>().toggle();
    await tester.pumpAndSettle();
    expect(
      GoRouter.of(tester.element(find.byType(ProfilePage))),
      same(navigation),
    );
    expect(
      navigation.routeInformationProvider.value.uri.path,
      AppRoutes.profile,
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Billetera'));
    await tester.pumpAndSettle();
    expect(find.byType(WalletHomePage), findsOneWidget);
  });

  testWidgets('logout desde perfil vuelve al login y atrás no abre el shell', (
    tester,
  ) async {
    repository.user = testAuthUser;
    await openAuthApp(tester, repository);
    final navigation = router(tester, WalletHomePage);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text(testAuthUser.uid), findsOneWidget);
    await tapVisible(tester, find.text('Cerrar sesión'));
    expect(repository.logoutCalls, 1);
    expect(navigation.routeInformationProvider.value.uri.path, AppRoutes.login);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
  });

  testWidgets('detalle usa el parámetro id y permite volver sin pila', (
    tester,
  ) async {
    repository.user = testAuthUser;
    await openAuthApp(tester, repository);
    final navigation = router(tester, WalletHomePage);
    navigation.goNamed(
      AppRoutes.movementName,
      pathParameters: {'id': 'tx-001'},
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<MovementDetailPage>(find.byType(MovementDetailPage)).id,
      'tx-001',
    );
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('tx-001'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(WalletHomePage), findsOneWidget);
    navigation.go('/movement/no-existe');
    await tester.pumpAndSettle();
    expect(find.text('Movimiento no encontrado'), findsOneWidget);
    await tapVisible(tester, find.text('Volver a la billetera'));
    expect(find.byType(WalletHomePage), findsOneWidget);
  });

  testWidgets('ruta inexistente muestra error con salida con y sin sesión', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    final navigation = router(tester, LoginPage);
    navigation.go('/no-existe');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorPage), findsOneWidget);
    await tapVisible(tester, find.text('Ir al inicio'));
    expect(find.byType(LoginPage), findsOneWidget);
    repository.changeUser(testAuthUser);
    await tester.pumpAndSettle();
    navigation.go('/no-existe');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorPage), findsOneWidget);
    await tapVisible(tester, find.text('Ir al inicio'));
    expect(find.byType(WalletHomePage), findsOneWidget);
  });
}
