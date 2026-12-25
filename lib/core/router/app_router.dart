import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'app_routes.dart';
import 'go_router_refresh_stream.dart';
import 'splash_page.dart';
import 'shell_scaffold.dart';
import 'route_error_page.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_page.dart';

class AppRouter {
  AppRouter({
    required AuthBloc authBloc,
    required FirebaseStatus firebaseStatus,
    required bool showDemoHint,
  }) : _authBloc = authBloc {
    _refresh = GoRouterRefreshStream(authBloc.stream);
    router = GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: AppRoutes.splash,
      refreshListenable: _refresh,
      redirect: _redirect,
      errorBuilder: (_, _) => const RouteErrorPage(),
      routes: [
        GoRoute(path: '/', redirect: (_, _) => AppRoutes.splash),
        GoRoute(
          path: AppRoutes.splash,
          name: AppRoutes.splashName,
          builder: (_, _) => const SplashPage(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: AppRoutes.loginName,
          builder: (_, _) => LoginPage(showDemoHint: showDemoHint),
        ),
        GoRoute(
          path: AppRoutes.register,
          name: AppRoutes.registerName,
          builder: (_, _) => RegisterPage(showDemoHint: showDemoHint),
        ),
        GoRoute(
          path: AppRoutes.movement,
          name: AppRoutes.movementName,
          builder: (_, state) =>
              MovementDetailPage(id: state.pathParameters['id']!),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => ShellScaffold(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  name: AppRoutes.homeName,
                  builder: (context, _) => BlocBuilder<AuthBloc, AuthState>(
                    builder: (_, state) => WalletHomePage(
                      firebaseStatus: firebaseStatus,
                      user: state is AuthAuthenticated ? state.user : null,
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.dashboard,
                  name: AppRoutes.dashboardName,
                  builder: (_, _) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  name: AppRoutes.profileName,
                  builder: (_, _) => const ProfilePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.settings,
                  name: AppRoutes.settingsName,
                  builder: (_, _) => const SettingsPage(),
                  routes: [
                    GoRoute(
                      path: AppRoutes.settingsSection,
                      name: AppRoutes.settingsSectionName,
                      builder: (_, state) => SettingsSectionPage(
                        section: state.pathParameters['section']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
  final AuthBloc _authBloc;
  late final GoRouterRefreshStream _refresh;
  late final GoRouter router;
  final navigatorKey = GlobalKey<NavigatorState>();
  bool _sessionResolved = false;
  String? _initialPrivateLocation;

  String? _redirect(BuildContext context, GoRouterState route) {
    final state = _authBloc.state;
    final path = route.uri.path;
    final access = path == AppRoutes.login || path == AppRoutes.register;
    final splash = path == AppRoutes.splash || path == '/';
    final private =
        path == AppRoutes.home ||
        path == AppRoutes.dashboard ||
        path == AppRoutes.profile ||
        path == AppRoutes.settings ||
        path.startsWith('${AppRoutes.settings}/') ||
        path.startsWith('/movement/');
    // No convertir una ruta desconocida en login: errorBuilder ofrece salida.
    if (route.error != null) return null;
    if (state is AuthInitial || (state is AuthLoading && !_sessionResolved)) {
      // Retener solo rutas internas privadas mientras se restaura la sesión.
      // Así un enlace en arranque frío no se pierde ni muestra datos antes de auth.
      if (private) _initialPrivateLocation = route.uri.path;
      return splash ? null : AppRoutes.splash;
    }
    if (state is AuthLoading) return null;
    _sessionResolved = true;
    if (state is AuthAuthenticated) {
      final initial = _initialPrivateLocation;
      _initialPrivateLocation = null;
      if (splash && initial != null) return initial;
      return access || splash ? AppRoutes.home : null;
    }
    // Sin sesión se exige login; no se reproduce el enlace tras autenticarse.
    _initialPrivateLocation = null;
    return private || splash ? AppRoutes.login : null;
  }

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}
