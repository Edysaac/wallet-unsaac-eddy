import 'helpers/fake_github_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'helpers/fake_air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_bloc.dart';
import 'helpers/fake_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_selector.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

class CountingRepository extends InMemoryWalletRepository {
  CountingRepository() : super(latency: Duration.zero);
  int calls = 0;

  @override
  Future<WalletSummary> loadSummary() {
    calls++;
    return super.loadSummary();
  }
}

void main() {
  testWidgets('oculta y recupera importes sin recargar datos', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final prefs = ThemePreferences(await SharedPreferences.getInstance());
    final repository = CountingRepository();
    await tester.pumpWidget(
      RepositoryProvider<WalletRepository>.value(
        value: repository,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  GithubProfileBloc(repository: FakeGithubProfileRepository()),
            ),
            BlocProvider(
              create: (_) =>
                  AirQualityBloc(repository: FakeAirQualityRepository()),
            ),
            BlocProvider(
              create: (_) => WeatherBloc(repository: FakeWeatherRepository()),
            ),
            BlocProvider(create: (_) => ThemeCubit(preferences: prefs)),
            BlocProvider(create: (_) => PrivacyCubit()),
            BlocProvider(
              create: (_) =>
                  MovementsBloc(repository: repository)
                    ..add(const MovementsStarted()),
            ),
          ],
          child: const MaterialApp(
            home: WalletHomePage(
              firebaseStatus: FirebaseStatus.notConfigured(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(find.text('S/ 1,770.00'), findsOneWidget);
    expect(find.text('S/ 495.40'), findsOneWidget);
    expect(find.text('+ S/ 1,200.00'), findsOneWidget);
    await tester.tap(find.byTooltip('Ocultar saldo'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsNothing);
    expect(find.text('S/ 1,770.00'), findsNothing);
    expect(find.text('S/ 495.40'), findsNothing);
    expect(find.text('+ S/ 1,200.00'), findsNothing);
    expect(find.text('••••••'), findsWidgets);
    await tester.tap(find.byTooltip('Mostrar saldo'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(find.text('+ S/ 1,200.00'), findsOneWidget);
    expect(repository.calls, 1);
  });

  testWidgets('seleccionar color conserva el modo y el resumen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = ThemePreferences(await SharedPreferences.getInstance());
    final repository = CountingRepository();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                GithubProfileBloc(repository: FakeGithubProfileRepository()),
          ),
          BlocProvider(
            create: (_) =>
                AirQualityBloc(repository: FakeAirQualityRepository()),
          ),
          BlocProvider(
            create: (_) => WeatherBloc(repository: FakeWeatherRepository()),
          ),
          BlocProvider(
            create: (_) =>
                ThemeCubit(preferences: prefs, initialMode: ThemeMode.dark),
          ),
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider(
            create: (_) =>
                MovementsBloc(repository: repository)
                  ..add(const MovementsStarted()),
          ),
        ],
        child: const MaterialApp(
          home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Elegir color'));
    await tester.pumpAndSettle();
    expect(find.byType(SeedColorSelector), findsOneWidget);
    await tester.tap(find.byTooltip('Azul'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(SeedColorSelector));
    expect(context.read<ThemeCubit>().state.mode, ThemeMode.dark);
    expect(
      context.read<ThemeCubit>().state.seedColor,
      SeedColorSelector.colors[1].$2,
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(repository.calls, 1);
  });
}
