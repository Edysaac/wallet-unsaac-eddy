import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  final income = Movement(
    id: 'a',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );
  final expense = Movement(
    id: 'b',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 20,
    type: MovementType.expense,
    date: DateTime(2026, 11, 2),
  );
  final otherIncome = Movement(
    id: 'c',
    title: 'Venta',
    category: 'Extra',
    amount: 50,
    type: MovementType.income,
    date: DateTime(2026, 11, 3),
  );
  final extraExpense = Movement(
    id: 'd',
    title: 'Almuerzo',
    category: 'Comida',
    amount: 10,
    type: MovementType.expense,
    date: DateTime(2026, 11, 4),
  );
  final extraIncome = Movement(
    id: 'e',
    title: 'Ingreso extra',
    category: 'Extra',
    amount: 50,
    type: MovementType.income,
    date: DateTime(2026, 11, 4),
  );
  final summary = WalletSummary(
    movements: List.unmodifiable([income, expense, otherIncome]),
  );
  final ready = MovementsReady(summary);
  MovementsBloc buildBloc() => MovementsBloc(
    repository: InMemoryWalletRepository(
      latency: Duration.zero,
      movements: summary.movements,
    ),
  );

  blocTest<MovementsBloc, MovementsState>(
    'busca por categoría sin distinguir mayúsculas, combina tipo y conserva saldo',
    build: buildBloc,
    seed: () => ready.copyWith(filter: MovementFilter.income),
    act: (bloc) => bloc.add(const MovementsSearchChanged('  eXtRa  ')),
    expect: () => [
      ready.copyWith(filter: MovementFilter.income, query: '  eXtRa  '),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements, [otherIncome]);
      expect(state.summary.balance, 130);
      expect(state.copyWith(isSaving: true).query, '  eXtRa  ');
    },
  );

  for (final (filter, visible) in [
    (MovementFilter.income, [income, otherIncome]),
    (MovementFilter.expense, [expense]),
    (MovementFilter.all, [income, expense, otherIncome]),
  ]) {
    blocTest<MovementsBloc, MovementsState>(
      'filtro ${filter.name}: muestra el tipo seleccionado y conserva resumen y saldo',
      build: buildBloc,
      seed: () => filter == MovementFilter.all
          ? ready.copyWith(filter: MovementFilter.expense)
          : ready,
      act: (bloc) => bloc.add(MovementsFilterChanged(filter)),
      expect: () => [ready.copyWith(filter: filter)],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, visible);
        expect(state.summary, same(summary));
        expect(state.summary.balance, 130);
        expect(state.summary.income, 150);
        expect(state.summary.expenses, 20);
      },
    );
  }

  test(
    'copyWith conserva el filtro; props y el evento distinguen filtros y la lista es inmutable',
    () {
      final filtered = ready.copyWith(filter: MovementFilter.income);
      expect(ready.filter, MovementFilter.all);
      expect(filtered, isNot(ready));
      expect(filtered.copyWith(isSaving: true).filter, MovementFilter.income);
      expect(filtered.visibleMovements, [income, otherIncome]);
      expect(() => filtered.visibleMovements.clear(), throwsUnsupportedError);
      expect(
        const MovementsFilterChanged(MovementFilter.income),
        const MovementsFilterChanged(MovementFilter.income),
      );
      expect(
        const MovementsFilterChanged(MovementFilter.income),
        isNot(const MovementsFilterChanged(MovementFilter.expense)),
      );
    },
  );

  for (final state in <MovementsState>[
    const MovementsInitial(),
    const MovementsLoading(),
    MovementsFailure('Error', previousReady: ready),
  ]) {
    blocTest<MovementsBloc, MovementsState>(
      'ignora el filtro fuera de Ready: ${state.runtimeType}',
      build: buildBloc,
      seed: () => state,
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => <MovementsState>[],
    );
  }

  blocTest<MovementsBloc, MovementsState>(
    'repetir el filtro actual no emite un estado duplicado',
    build: buildBloc,
    seed: () => ready,
    act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
    expect: () => <MovementsState>[],
  );

  blocTest<MovementsBloc, MovementsState>(
    'el alta conserva el filtro incluso si el movimiento agregado no coincide',
    build: buildBloc,
    seed: () => ready.copyWith(filter: MovementFilter.income),
    act: (bloc) => bloc.add(MovementAdded(extraExpense)),
    expect: () => [
      ready.copyWith(filter: MovementFilter.income, isSaving: true),
      MovementsReady(
        WalletSummary(movements: [...summary.movements, extraExpense]),
        filter: MovementFilter.income,
      ),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements, [income, otherIncome]);
      expect(state.summary.balance, 120);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'recargar el resumen conserva el filtro seleccionado',
    build: buildBloc,
    seed: () => ready.copyWith(filter: MovementFilter.expense),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      ready.copyWith(filter: MovementFilter.expense),
    ],
  );

  test(
    'un filtro cambiado durante el guardado sobrevive a la respuesta pendiente',
    () async {
      final repository = _PendingAddRepository(summary.movements);
      final bloc = MovementsBloc(repository: repository);
      final loaded = bloc.stream.firstWhere((state) => state is MovementsReady);
      bloc.add(const MovementsStarted());
      await loaded;
      final saving = bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.isSaving,
      );
      bloc.add(MovementAdded(extraIncome));
      await saving;
      final filtered = bloc.stream.firstWhere(
        (state) =>
            state is MovementsReady && state.filter == MovementFilter.expense,
      );
      bloc.add(const MovementsFilterChanged(MovementFilter.expense));
      await filtered;
      final completed = bloc.stream.firstWhere(
        (state) => state is MovementsReady && !state.isSaving,
      );
      repository.completion.complete();
      final result = await completed as MovementsReady;
      expect(result.filter, MovementFilter.expense);
      expect(result.visibleMovements, [expense]);
      expect(result.summary.balance, 180);
      await bloc.close();
    },
  );
}

class _PendingAddRepository extends InMemoryWalletRepository {
  _PendingAddRepository(List<Movement> movements)
    : super(latency: Duration.zero, movements: movements);
  final completion = Completer<void>();

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await completion.future;
    return super.addMovement(movement);
  }
}
