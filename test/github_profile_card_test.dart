import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/github_profile/domain/failures/github_profile_failure.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/widgets/github_profile_card.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_air_quality_repository.dart';
import 'helpers/fake_weather_repository.dart';
import 'helpers/fake_github_profile_repository.dart';

void main() {
  testWidgets(
    'UI distingue 401 y 403 y recupera perfil sin mostrar credenciales',
    (tester) async {
      final repository = FakeGithubProfileRepository()
        ..handler = () async => throw const GithubProfileException(
          GithubProfileFailureReason.unauthorized,
          GithubProfileMessages.unauthorized,
        );
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => GithubProfileBloc(repository: repository),
          child: const MaterialApp(home: Scaffold(body: GithubProfileCard())),
        ),
      );
      expect(repository.calls, 0);
      await tester.tap(find.text('Consultar perfil GitHub'));
      await tester.pumpAndSettle();
      expect(find.text(GithubProfileMessages.unauthorized), findsOneWidget);
      repository.handler = () async => throw const GithubProfileException(
        GithubProfileFailureReason.forbidden,
        GithubProfileMessages.forbidden,
      );
      await tester.tap(find.text('Reintentar GitHub'));
      await tester.pumpAndSettle();
      expect(find.text(GithubProfileMessages.forbidden), findsOneWidget);
      repository.handler = () async => testGithubProfile;
      await tester.tap(find.text('Reintentar GitHub'));
      await tester.pumpAndSettle();
      expect(find.text('Autenticado como @usuario-prueba'), findsOneWidget);
      expect(find.text('Repositorios públicos: 2'), findsOneWidget);
    },
  );

  testWidgets('401 de GitHub no altera clima, aire ni CRUD', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final github = FakeGithubProfileRepository()
      ..handler = () async => throw const GithubProfileException(
        GithubProfileFailureReason.unauthorized,
        GithubProfileMessages.unauthorized,
      );
    final wallet = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    final weather = FakeWeatherRepository();
    final air = FakeAirQualityRepository();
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
        githubProfileRepository: github,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar aire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar perfil GitHub'));
    await tester.pumpAndSettle();
    expect(find.text(GithubProfileMessages.unauthorized), findsOneWidget);
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(find.text('PM2.5: 1.0 μg/m³'), findsOneWidget);
    final bloc = tester
        .element(find.byType(WalletHomePage))
        .read<MovementsBloc>();
    bloc.add(
      MovementAdded(
        Movement(
          id: 'github-independent',
          title: 'Ingreso con GitHub rechazado',
          category: 'Prueba',
          amount: 40,
          type: MovementType.income,
          date: DateTime(2026, 12, 25),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect((bloc.state as MovementsReady).summary.balance, 40);
    expect(weather.calls, 1);
    expect(air.calls, 1);
    expect(github.calls, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(wallet.dispose);
  });
}
