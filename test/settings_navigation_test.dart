import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible;
import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository(user: testAuthUser));
  tearDown(() => repository.dispose());

  Future<void> tab(WidgetTester tester, String label) =>
      tapVisible(tester, find.widgetWithText(NavigationDestination, label));

  testWidgets('goNamed lee section y las cuatro ramas conservan estado y pila', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    final home = tester.element(find.byType(WalletHomePage));
    final movements = home.read<MovementsBloc>();
    movements.add(const MovementsFilterChanged(MovementFilter.income));
    await tester.pumpAndSettle();
    final router = GoRouter.of(home);
    await tab(tester, 'Perfil');
    final profile = tester.element(find.byType(ProfilePage));
    await tab(tester, 'Ajustes');
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
      hasLength(4),
    );
    await tapVisible(tester, find.text('Apariencia'));
    expect(
      router.routeInformationProvider.value.uri.path,
      '/settings/appearance',
    );
    final sectionElement = tester.element(find.byType(SettingsSectionPage));
    expect(
      tester
          .widget<SettingsSectionPage>(find.byType(SettingsSectionPage))
          .section,
      'appearance',
    );
    await tapVisible(tester, find.text('Oscuro'));
    expect(sectionElement.read<ThemeCubit>().state.mode, ThemeMode.dark);
    expect(GoRouter.of(sectionElement), same(router));
    await tab(tester, 'Perfil');
    expect(tester.element(find.byType(ProfilePage)), same(profile));
    await tab(tester, 'Billetera');
    expect(tester.element(find.byType(WalletHomePage)), same(home));
    expect((movements.state as MovementsReady).filter, MovementFilter.income);
    await tab(tester, 'Ajustes');
    expect(
      router.routeInformationProvider.value.uri.path,
      '/settings/appearance',
    );
    expect(
      tester.element(find.byType(SettingsSectionPage)),
      same(sectionElement),
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Privacidad'));
    expect(router.routeInformationProvider.value.uri.path, '/settings/privacy');
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tab(tester, 'Perfil');
    await tab(tester, 'Ajustes');
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
  });

  testWidgets('parámetro inválido tiene salida y ajustes exige sesión', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    final router = GoRouter.of(tester.element(find.byType(WalletHomePage)));
    router.goNamed(
      AppRoutes.settingsSectionName,
      pathParameters: {'section': 'no-existe'},
    );
    await tester.pumpAndSettle();
    expect(find.text('Sección no válida'), findsOneWidget);
    expect(find.text('La sección de ajustes no existe.'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Tema de la aplicación'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tapVisible(tester, find.text('Volver a ajustes'));
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.settings);
    expect(find.byType(SettingsPage), findsOneWidget);
    repository.changeUser(null);
    await tester.pumpAndSettle();
    for (final path in [
      AppRoutes.settings,
      '/settings/privacy',
      '/settings/no-existe',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(SettingsSectionPage), findsNothing);
    }
  });
}
