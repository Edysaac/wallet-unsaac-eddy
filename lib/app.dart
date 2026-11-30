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
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_gate.dart';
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
const _localAuth = bool.fromEnvironment('AUTH_LOCAL');
const _simulateExpiration = bool.fromEnvironment('SIMULAR_EXPIRACION');
const _simulateLogoutError = bool.fromEnvironment('SIMULAR_ERROR_CIERRE');
// Permite capturar el guardado con --dart-define=LATENCIA_MS=3000.
const _latencia = Duration(
  milliseconds: int.fromEnvironment('LATENCIA_MS', defaultValue: 350),
);

class _FailOnceRepository implements WalletRepository {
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
  Future<WalletSummary> updateMovement(Movement movement) =>
      _delegate.updateMovement(movement);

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
    this.initialMode = ThemeMode.system,
    this.repository,
    this.authRepository,
  });

  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final ThemeMode initialMode;
  final WalletRepository? repository;
  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              authRepository ??
              (firebaseStatus.isReady &&
                      !_localAuth &&
                      !_simulateExpiration &&
                      !_simulateLogoutError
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
              ((_simularError || _simularErrorAlta)
                  ? _FailOnceRepository()
                  : InMemoryWalletRepository(latency: _latencia)),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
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
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: 'Wallet UNSAAC',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(themeState.seedColor),
              darkTheme: AppTheme.dark(themeState.seedColor),
              themeMode: themeState.mode,
              home: AuthGate(
                firebaseStatus: firebaseStatus,
                showDemoHint:
                    context.read<AuthRepository>() is InMemoryAuthRepository,
              ),
            );
          },
        ),
      ),
    );
  }
}
