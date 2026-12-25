import 'helpers/fake_github_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'helpers/fake_air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_bloc.dart';
import 'helpers/fake_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'balance_cubit_test.dart' show TestRepository;

void main() {
  testWidgets('muestra carga, error y éxito al reintentar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final prefs = ThemePreferences(await SharedPreferences.getInstance());
    final first = Completer<WalletSummary>();
    final second = Completer<WalletSummary>();
    final repository = TestRepository([
      () => first.future,
      () => second.future,
    ]);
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
          BlocProvider(create: (_) => ThemeCubit(preferences: prefs)),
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
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    first.completeError(Exception('sin conexión'));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudieron cargar los movimientos.'),
      findsNWidgets(2),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reintentar'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    second.complete(const WalletSummary(movements: []));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    expect(repository.calls, 2);
  });
}
