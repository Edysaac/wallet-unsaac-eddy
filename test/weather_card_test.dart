import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_weather_repository.dart';

void main() {
  testWidgets('inicial, carga y éxito se disparan desde Consultar clima', (
    tester,
  ) async {
    final pending = Completer<Weather>();
    final repository = FakeWeatherRepository()..handler = () => pending.future;
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => WeatherBloc(repository: repository),
        child: const MaterialApp(home: Scaffold(body: WeatherCard())),
      ),
    );
    expect(find.text('Consultar clima'), findsOneWidget);
    expect(repository.calls, 0);
    await tester.tap(find.text('Consultar clima'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(testWeather);
    await tester.pumpAndSettle();
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(find.text('Parcialmente nublado'), findsOneWidget);
    expect(find.text('Viento: 5.2 km/h'), findsOneWidget);
    expect(find.text('Actualizar clima'), findsOneWidget);
  });

  testWidgets('el error del clima permite reintento y no bloquea movimientos', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final weather = FakeWeatherRepository()
      ..handler = () async => throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    final wallet = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        themePreferences: ThemePreferences(
          await SharedPreferences.getInstance(),
        ),
        authRepository: FakeAuthRepository(user: testAuthUser),
        repository: wallet,
        weatherRepository: weather,
      ),
    );
    await tester.pumpAndSettle();
    expect(weather.calls, 0);
    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    expect(find.text(WeatherMessages.network), findsOneWidget);
    final bloc = tester
        .element(find.byType(WalletHomePage))
        .read<MovementsBloc>();
    bloc.add(
      MovementAdded(
        Movement(
          id: 'weather-independent',
          title: 'Ingreso con clima caído',
          category: 'Prueba',
          amount: 50,
          type: MovementType.income,
          date: DateTime(2026, 12, 25),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 50);
    expect(find.text('Ingreso con clima caído'), findsOneWidget);
    expect(find.text(WeatherMessages.network), findsOneWidget);
    weather.handler = () async => testWeather;
    await tester.tap(find.widgetWithText(TextButton, 'Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(weather.calls, 2);
    expect((bloc.state as MovementsReady).summary.balance, 50);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(wallet.dispose);
  });
}
