import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/core/config/app_environment.dart';
import 'package:wallet_unsaac/features/github_profile/data/repositories/github_api_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/domain/repositories/github_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'package:wallet_unsaac/features/air_quality/data/repositories/open_meteo_air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/domain/repositories/air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_bloc.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

// Activado únicamente con --dart-define=SIMULAR_ERROR=true para la demostración.
const _simularError = bool.fromEnvironment('SIMULAR_ERROR');
const _simularErrorAlta = bool.fromEnvironment('SIMULAR_ERROR_ALTA');
const _simulateUpdateError = bool.fromEnvironment('SIMULAR_ERROR_EDICION');
const _localAuth = bool.fromEnvironment('AUTH_LOCAL');
const _simulateExpiration = bool.fromEnvironment('SIMULAR_EXPIRACION');
const _simulateLogoutError = bool.fromEnvironment('SIMULAR_ERROR_CIERRE');
// Permite capturar el guardado con --dart-define=LATENCIA_MS=3000.
const _latencia = Duration(
  milliseconds: int.fromEnvironment('LATENCIA_MS', defaultValue: 350),
);

class _FailOnceRepository implements WalletRepository {
  @override
  Stream<WalletSummary> watchSummary() => _delegate.watchSummary();
  @override
  Stream<WalletSummary> watchDeleted() => _delegate.watchDeleted();
  @override
  Future<WalletSummary> restoreMovement(String id) =>
      _delegate.restoreMovement(id);
  @override
  Future<WalletSummary> softDelete(String id) => _delegate.softDelete(id);
  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      _delegate.watchMonth(month);
  final WalletRepository _delegate = InMemoryWalletRepository(
    latency: _latencia,
  );
  bool _failed = false;

  @override
  Future<WalletSummary> loadSummary() async {
    if (_simularError && !_failed) {
      _failed = true;
      throw Exception('Error simulado');
    }
    return _delegate.loadSummary();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    if (_simularErrorAlta && !_addFailed) {
      _addFailed = true;
      await Future<void>.delayed(_latencia);
      throw Exception('Error de alta simulado');
    }
    return _delegate.addMovement(movement);
  }

  bool _addFailed = false;

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    if (_simulateUpdateError && !_updateFailed) {
      _updateFailed = true;
      await Future<void>.delayed(const Duration(seconds: 3));
      throw Exception('Fallo de edición simulado');
    }
    return _delegate.updateMovement(movement);
  }

  bool _updateFailed = false;

  @override
  Future<WalletSummary> removeMovement(String movementId) =>
      _delegate.removeMovement(movementId);

  @override
  Future<WalletSummary> clearMovements() => _delegate.clearMovements();
}

/// Raíz de la aplicación.
///
/// Aquí se inyectan las dependencias que el resto del árbol necesita:
/// - `RepositoryProvider<WalletRepository>`: capa de datos disponible para
///   cualquier pantalla o bloc.
/// - `MovementsBloc`: resumen y operaciones de la Sesión 2.
/// - `ThemeCubit` y `PrivacyCubit`: preferencias de la Sesión 1.
/// Los providers se mantienen por encima de MaterialApp al cambiar el tema.
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    required this.themePreferences,
    this.environment = AppEnvironment.prod,
    this.initialMode = ThemeMode.system,
    this.repository,
    this.authRepository,
    this.weatherRepository,
    this.airQualityRepository,
    this.githubProfileRepository,
  });

  final FirebaseStatus firebaseStatus;
  final AppEnvironment environment;
  final ThemePreferences themePreferences;
  final ThemeMode initialMode;
  final WalletRepository? repository;
  final AuthRepository? authRepository;
  final WeatherRepository? weatherRepository;
  final AirQualityRepository? airQualityRepository;
  final GithubProfileRepository? githubProfileRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<GithubProfileRepository>(
          create: (_) =>
              githubProfileRepository ?? GithubApiProfileRepository(),
          dispose: (repository) {
            if (githubProfileRepository == null &&
                repository is GithubApiProfileRepository) {
              repository.dispose();
            }
          },
        ),
        RepositoryProvider<AirQualityRepository>(
          create: (_) =>
              airQualityRepository ?? OpenMeteoAirQualityRepository(),
          dispose: (repository) {
            if (airQualityRepository == null &&
                repository is OpenMeteoAirQualityRepository) {
              repository.dispose();
            }
          },
        ),
        RepositoryProvider<WeatherRepository>(
          create: (_) => weatherRepository ?? OpenMeteoWeatherRepository(),
          dispose: (repository) {
            if (weatherRepository == null &&
                repository is OpenMeteoWeatherRepository) {
              repository.dispose();
            }
          },
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              authRepository ??
              (environment.usesFirebase &&
                      firebaseStatus.isReady &&
                      !_localAuth &&
                      !_simulateExpiration &&
                      !_simulateLogoutError &&
                      !_simulateUpdateError
                  ? FirebaseAuthRepository()
                  : InMemoryAuthRepository(
                      sessionDuration: _simulateExpiration
                          ? const Duration(seconds: 15)
                          : null,
                      failFirstSignOut: _simulateLogoutError,
                    )),
          dispose: (repository) {
            if (authRepository == null &&
                repository is InMemoryAuthRepository) {
              repository.dispose();
            }
          },
        ),
        RepositoryProvider<WalletRepository>(
          create: (_) =>
              repository ??
              ((_simularError || _simularErrorAlta || _simulateUpdateError)
                  ? _FailOnceRepository()
                  : InMemoryWalletRepository(latency: _latencia)),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => GithubProfileBloc(
              repository: context.read<GithubProfileRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) => AirQualityBloc(
              repository: context.read<AirQualityRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) =>
                WeatherBloc(repository: context.read<WeatherRepository>()),
          ),
          BlocProvider(
            lazy: false,
            create: (context) =>
                AuthBloc(repository: context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (_) => ThemeCubit(
              preferences: themePreferences,
              initialMode: initialMode,
            ),
          ),
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider(
            // Cargar al entrar en la billetera permite escuchar el error inicial.
            create: (context) =>
                MovementsBloc(repository: context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
        ],
        child: _RouterApp(
          firebaseStatus: firebaseStatus,
          environment: environment,
        ),
      ),
    );
  }
}

/// Su State conserva el router incluso si ThemeCubit reconstruye MaterialApp.
class _RouterApp extends StatefulWidget {
  const _RouterApp({required this.firebaseStatus, required this.environment});
  final FirebaseStatus firebaseStatus;
  final AppEnvironment environment;
  @override
  State<_RouterApp> createState() => _RouterAppState();
}

class _RouterAppState extends State<_RouterApp> {
  late final AppRouter _appRouter;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(
      authBloc: context.read<AuthBloc>(),
      firebaseStatus: widget.firebaseStatus,
      showDemoHint: context.read<AuthRepository>() is InMemoryAuthRepository,
    );
  }

  static String? _message(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        current is AuthUnauthenticated ||
        (_message(current) != null && _message(current) != _message(previous)),
    listener: (context, state) {
      if (state is AuthUnauthenticated) {
        _appRouter.navigatorKey.currentState?.popUntil(
          (route) => route is! PopupRoute,
        );
      }
      if (_message(state) == null) return;
      // Mostrar mensajes cuando el router haya montado la nueva pantalla.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final expired =
            state is AuthUnauthenticated &&
            state.sessionEndReason == AuthSessionEndReason.expired;
        _messenger.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(_message(state)!),
              duration: Duration(seconds: expired ? 20 : 4),
              action: expired
                  ? SnackBarAction(
                      label: 'Volver a iniciar sesión',
                      onPressed: () {
                        _appRouter.router.goNamed(AppRoutes.loginName);
                        context.read<AuthBloc>().add(
                          const AuthSessionMessageDismissed(),
                        );
                      },
                    )
                  : null,
            ),
          );
      });
    },
    child: BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) => MaterialApp.router(
        title: widget.environment.title,
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messenger,
        theme: AppTheme.light(themeState.seedColor),
        darkTheme: AppTheme.dark(themeState.seedColor),
        themeMode: themeState.mode,
        routerConfig: _appRouter.router,
        builder: (context, child) {
          final content = widget.environment == AppEnvironment.dev
              ? Banner(
                  message: 'DEV',
                  location: BannerLocation.topEnd,
                  child: child!,
                )
              : child!;
          if (!widget.environment.usesFirebase ||
              context.read<AuthRepository>() is! FirebaseAuthRepository ||
              _simularError ||
              _simularErrorAlta ||
              _simulateUpdateError ||
              context.findAncestorWidgetOfExactType<WalletApp>()?.repository !=
                  null) {
            return content;
          }
          return BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (_, next) => next is! AuthLoading,
            builder: (context, state) {
              if (state is! AuthAuthenticated) return content;
              final uid = state.user.uid;
              return RepositoryProvider<WalletRepository>(
                key: ValueKey(uid),
                create: (_) =>
                    FirestoreWalletRepository(FirebaseFirestore.instance, uid),
                child: BlocProvider(
                  create: (context) => MovementsBloc(
                    repository: context.read<WalletRepository>(),
                    reactive: true,
                  )..add(const MovementsStarted()),
                  child: content,
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
