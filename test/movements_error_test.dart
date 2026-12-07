import 'helpers/movement_form_actions.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'helpers/fake_auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

void main() {
  final movement = Movement(
    id: 'tx',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );
  final ready = MovementsReady(
    WalletSummary(movements: List.unmodifiable([movement])),
  );

  test('Failure compara mensaje y contenido conservado, sin cambiar Ready', () {
    final failure = MovementsFailure('Error', previousReady: ready);
    expect(failure, MovementsFailure('Error', previousReady: ready.copyWith()));
    expect(failure, isNot(const MovementsFailure('Error')));
    expect(ready.isSaving, isFalse);
    expect(failure.previousReady!.summary.balance, 100);
  });

  for (final (event, message) in <(MovementsEvent, String)>[
    (const MovementRemoved('tx'), MovementsBloc.removeFailureMessage),
    (
      MovementUpdated(movement.copyWith(amount: 200)),
      MovementsBloc.updateFailureMessage,
    ),
    (const MovementsCleared(), MovementsBloc.clearFailureMessage),
  ]) {
    blocTest<MovementsBloc, MovementsState>(
      '${event.runtimeType}: conserva el contenido al fallar la mutación',
      build: () => MovementsBloc(repository: _FailingMutationsRepository()),
      seed: () => ready,
      act: (bloc) => bloc.add(event),
      expect: () => [
        if (event is MovementUpdated)
          ready.copyWith(
            summary: WalletSummary(movements: [event.movement]),
            isSaving: true,
          ),
        MovementsFailure(message, previousReady: ready),
      ],
    );
  }

  blocTest<MovementsBloc, MovementsState>(
    'un reintento fallido conserva el contexto anterior al Loading',
    build: () => MovementsBloc(repository: _ErrorRepository(failLoads: 1)),
    seed: () =>
        MovementsFailure(MovementsBloc.addFailureMessage, previousReady: ready),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      MovementsFailure(MovementsBloc.loadFailureMessage, previousReady: ready),
    ],
  );

  testWidgets(
    'fallo inicial muestra SnackBar y vista de error; Reintentar carga sin Firebase',
    (tester) async {
      final repository = _ErrorRepository(failLoads: 1);
      await _openApp(tester, repository);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(MovementsBloc.loadFailureMessage), findsNWidgets(2));
      expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
      expect(find.text('Saldo disponible'), findsNothing);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Reintentar'));
      await tester.pumpAndSettle();
      expect(repository.loadCalls, 2);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    },
  );

  testWidgets(
    'fallo de alta conserva lista y saldo; reintento recarga y la siguiente alta funciona',
    (tester) async {
      final repository = _ErrorRepository(failAdd: true);
      await _openApp(tester, repository);
      await tester.tap(find.text('Ingreso'));
      await completeMovementForm(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
      expect(find.text('Guardando…'), findsNothing);
      final bloc = tester
          .element(find.byType(WalletHomePage))
          .read<MovementsBloc>();
      expect((bloc.state as MovementsFailure).previousReady!.isSaving, isFalse);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Reintentar'));
      await tester.pumpAndSettle();
      expect(repository.loadCalls, 2);
      expect(repository.addCalls, 1);
      expect(bloc.state, isA<MovementsReady>());
      expect(find.text('7 registros'), findsOneWidget);
      await tester.tap(find.text('Ingreso'));
      await completeMovementForm(tester);
      await tester.pumpAndSettle();
      expect(find.text('S/ 1,424.60'), findsOneWidget);
      expect(find.text('8 registros'), findsOneWidget);
      expect(repository.addCalls, 2);
    },
  );

  testWidgets(
    'fallo de baja no elimina datos ni repite el SnackBar al reconstruir',
    (tester) async {
      final repository = _ErrorRepository(failRemove: true);
      await _openApp(tester, repository);
      await Scrollable.ensureVisible(
        tester.element(find.byTooltip('Eliminar Sueldo de prácticas')),
        alignment: 1,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Eliminar Sueldo de prácticas'));
      await confirmMovementDelete(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(MovementsBloc.removeFailureMessage), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.brightness_auto_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      // Descartar el aviso comprueba también que no haya otra copia en cola.
      ScaffoldMessenger.of(
        tester.element(find.byType(SnackBar)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.byIcon(Icons.light_mode_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
    },
  );
}

class _ErrorRepository extends InMemoryWalletRepository {
  _ErrorRepository({
    this.failLoads = 0,
    this.failAdd = false,
    this.failRemove = false,
  }) : super(latency: Duration.zero);
  int failLoads;
  bool failAdd;
  bool failRemove;
  int loadCalls = 0;
  int addCalls = 0;

  @override
  Future<WalletSummary> loadSummary() {
    loadCalls++;
    if (failLoads > 0) {
      failLoads--;
      return Future.error(Exception('Lectura fallida'));
    }
    return super.loadSummary();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) {
    addCalls++;
    if (failAdd) {
      failAdd = false;
      return Future.error(Exception('Alta fallida'));
    }
    return super.addMovement(movement);
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) {
    if (failRemove) return Future.error(Exception('Baja fallida'));
    return super.removeMovement(movementId);
  }
}

class _FailingMutationsRepository extends InMemoryWalletRepository {
  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('Error');
  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('Error');
  @override
  Future<WalletSummary> clearMovements() async => throw Exception('Error');
}

Future<void> _openApp(WidgetTester tester, _ErrorRepository repository) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    WalletApp(
      authRepository: FakeAuthRepository(user: testAuthUser),
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: ThemePreferences(await SharedPreferences.getInstance()),
      repository: repository,
    ),
  );
  await tester.pumpAndSettle();
}
