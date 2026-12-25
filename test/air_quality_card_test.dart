import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/air_quality/domain/failures/air_quality_failure.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/widgets/air_quality_card.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_air_quality_repository.dart';
import 'helpers/fake_weather_repository.dart';
import 'helpers/fake_auth_repository.dart';

void main() {
  testWidgets('segunda fuente falla y se recupera sin romper clima ni CRUD', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final air = FakeAirQualityRepository()
      ..handler = () async => throw const AirQualityException(
        AirQualityFailureReason.network,
        AirQualityMessages.network,
      );
    final weather = FakeWeatherRepository();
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
        airQualityRepository: air,
      ),
    );
    await tester.pumpAndSettle();
    expect(air.calls, 0);
    expect(weather.calls, 0);
    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    expect(find.text('18.5 °C'), findsOneWidget);
    await tester.tap(find.text('Consultar aire'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AirQualityCard),
        matching: find.text(AirQualityMessages.network),
      ),
      findsOneWidget,
    );
    expect(find.text('18.5 °C'), findsOneWidget);
    final bloc = tester
        .element(find.byType(WalletHomePage))
        .read<MovementsBloc>();
    final movement = Movement(
      id: 'independent',
      title: 'Movimiento con aire caído',
      category: 'Prueba',
      amount: 50,
      type: MovementType.income,
      date: DateTime(2026, 12, 25),
    );
    bloc.add(MovementAdded(movement));
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 50);
    bloc.add(MovementUpdated(movement.copyWith(amount: 60)));
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 60);
    bloc.add(const MovementRemoved('independent'));
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 0);
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(weather.calls, 1);
    air.handler = () async => testAirQuality;
    await tester.tap(find.text('Reintentar aire'));
    await tester.pumpAndSettle();
    expect(find.text('PM2.5: 1.0 μg/m³'), findsOneWidget);
    expect(find.text('PM10: 1.5 μg/m³'), findsOneWidget);
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(air.calls, 2);
    expect(weather.calls, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(wallet.dispose);
  });
}
