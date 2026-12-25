import 'helpers/fake_github_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'helpers/fake_air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_bloc.dart';
import 'helpers/fake_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'helpers/movement_form_actions.dart';
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

void main() {
  final movement = Movement(
    id: 'income',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );
  const empty = WalletSummary(movements: []);
  const ready = MovementsReady(empty);
  final saved = MovementsReady(WalletSummary(movements: [movement]));

  test('Ready empieza sin guardar y copyWith conserva los campos omitidos', () {
    expect(ready.isSaving, isFalse);
    final saving = ready.copyWith(isSaving: true);
    expect(saving.summary, same(empty));
    expect(saving.isSaving, isTrue);
    expect(ready.isSaving, isFalse);
    final changed = saving.copyWith(summary: saved.summary);
    expect(changed.summary, saved.summary);
    expect(changed.isSaving, isTrue);
    expect(changed.copyWith(isSaving: false), saved);
    expect(ready.copyWith(), ready);
  });

  test('la igualdad incluye isSaving además del resumen', () {
    expect(ready, isNot(ready.copyWith(isSaving: true)));
    expect(ready.copyWith(isSaving: true), ready.copyWith(isSaving: true));
  });

  blocTest<MovementsBloc, MovementsState>(
    'alta desde Ready emite la secuencia completa de guardado sin Loading',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      ),
    ),
    seed: () => ready,
    act: (bloc) => bloc.add(MovementAdded(movement)),
    expect: () => [ready.copyWith(isSaving: true), saved],
    verify: (bloc) => expect((bloc.state as MovementsReady).isSaving, isFalse),
  );

  blocTest<MovementsBloc, MovementsState>(
    'un fallo de alta termina el guardado y emite el mensaje estable',
    build: () => MovementsBloc(repository: _FailingAddRepository()),
    seed: () => ready,
    act: (bloc) => bloc.add(MovementAdded(movement)),
    expect: () => [
      ready.copyWith(isSaving: true),
      const MovementsFailure(
        MovementsBloc.addFailureMessage,
        previousReady: ready,
      ),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'no repite Ready con isSaving true si ya era el estado actual',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      ),
    ),
    seed: () => ready.copyWith(isSaving: true),
    act: (bloc) => bloc.add(MovementAdded(movement)),
    expect: () => [saved],
  );

  testWidgets(
    'Guardando conserva lista y saldo, bloquea nuevas altas y desaparece al terminar',
    (tester) async {
      final repository = _ControlledAddRepository();
      await _openApp(tester, repository);
      await tester.tap(find.widgetWithText(FilledButton, 'Ingreso'));
      await completeMovementForm(tester);
      await tester.pump();
      expect(find.text('Guardando…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
      final income = find.widgetWithText(FilledButton, 'Ingreso');
      final expense = find.widgetWithText(OutlinedButton, 'Egreso');
      expect(tester.widget<FilledButton>(income).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(expense).onPressed, isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Ingreso'));
      await tester.pump();
      expect(repository.calls, 1);
      repository.completion.complete();
      await tester.pumpAndSettle();
      expect(find.text('Guardando…'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('S/ 1,424.60'), findsOneWidget);
      expect(find.text('8 registros'), findsOneWidget);
      expect(tester.widget<FilledButton>(income).onPressed, isNotNull);
    },
  );

  testWidgets('un fallo retira Guardando y conserva la lista con un SnackBar', (
    tester,
  ) async {
    final repository = _ControlledAddRepository();
    await _openApp(tester, repository);
    await tester.tap(find.widgetWithText(FilledButton, 'Ingreso'));
    await completeMovementForm(tester);
    await tester.pump();
    expect(find.text('Guardando…'), findsOneWidget);
    repository.completion.completeError(Exception('No disponible'));
    await tester.pumpAndSettle();
    expect(find.text('Guardando…'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}

class _FailingAddRepository extends InMemoryWalletRepository {
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('No disponible');
}

class _ControlledAddRepository extends InMemoryWalletRepository {
  _ControlledAddRepository() : super(latency: Duration.zero);
  final completion = Completer<void>();
  int calls = 0;

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    calls++;
    await completion.future;
    return super.addMovement(movement);
  }
}

Future<void> _openApp(
  WidgetTester tester,
  _ControlledAddRepository repository,
) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = ThemePreferences(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              GithubProfileBloc(repository: FakeGithubProfileRepository()),
        ),
        BlocProvider(
          create: (_) => AirQualityBloc(repository: FakeAirQualityRepository()),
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
  await tester.pumpAndSettle();
}
