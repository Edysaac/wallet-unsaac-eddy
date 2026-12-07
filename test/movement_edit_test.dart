import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  final income = Movement(
    id: 'income',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );
  final expense = Movement(
    id: 'expense',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 20,
    type: MovementType.expense,
    date: DateTime(2026, 11, 2),
  );
  final last = Movement(
    id: 'last',
    title: 'Almuerzo',
    category: 'Comida',
    amount: 10,
    type: MovementType.expense,
    date: DateTime(2026, 11, 3),
  );
  final seed = [income, expense, last];

  test('copyWith sin cambios conserva los valores y el identificador', () {
    final copy = expense.copyWith();
    expect(copy, expense);
    expect(copy.id, 'expense');
    expect(identical(copy, expense), isFalse);
  });

  test(
    'copyWith modifica los cinco campos editables sin mutar el original',
    () {
      final edited = expense.copyWith(
        title: 'Venta',
        category: 'Extra',
        amount: 30,
        type: MovementType.income,
        date: DateTime(2026, 11, 4),
      );
      expect(
        edited,
        Movement(
          id: 'expense',
          title: 'Venta',
          category: 'Extra',
          amount: 30,
          type: MovementType.income,
          date: DateTime(2026, 11, 4),
        ),
      );
      expect(expense.amount, 20);
      expect(expense.title, 'Pasajes');
      expect(expense.type, MovementType.expense);
    },
  );

  test(
    'actualiza en la misma posición, sin duplicar ni alterar snapshots anteriores',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: seed,
      );
      final before = await repository.loadSummary();
      final edited = expense.copyWith(title: 'Pasajes corregidos', amount: 35);
      final after = await repository.updateMovement(edited);
      expect(after.movements, [income, edited, last]);
      expect(after.movements.map((m) => m.id), ['income', 'expense', 'last']);
      expect(after.balance, 55);
      expect(before.movements, seed);
      expect(before.balance, 70);
      expect(() => after.movements.clear(), throwsUnsupportedError);
      expect(await repository.loadSummary(), after);
      expect((await repository.updateMovement(edited)).movements, hasLength(3));
    },
  );

  test(
    'un identificador inexistente falla sin insertar otro movimiento',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: seed,
      );
      final unknown = Movement(
        id: 'unknown',
        title: 'Otro',
        category: 'Extra',
        amount: 1,
        type: MovementType.income,
        date: DateTime(2026, 11, 1),
      );
      await expectLater(repository.updateMovement(unknown), throwsException);
      expect((await repository.loadSummary()).movements, seed);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'MovementUpdated conserva id, posición y cantidad, y recalcula el saldo',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: seed,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: seed)),
    act: (bloc) => bloc.add(
      MovementUpdated(
        expense.copyWith(title: 'Pasajes corregidos', amount: 35),
      ),
    ),
    expect: () {
      final edited = MovementsReady(
        WalletSummary(
          movements: [
            income,
            expense.copyWith(title: 'Pasajes corregidos', amount: 35),
            last,
          ],
        ),
      );
      return [edited.copyWith(isSaving: true), edited];
    },
    verify: (bloc) {
      final summary = (bloc.state as MovementsReady).summary;
      expect(summary.balance, 55);
      expect(summary.movements, hasLength(3));
      expect(summary.movements[1].id, expense.id);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'actualizar sin cambios suprime un estado duplicado',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: seed,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: seed)),
    act: (bloc) => bloc.add(MovementUpdated(expense.copyWith())),
    expect: () => <MovementsState>[],
  );

  blocTest<MovementsBloc, MovementsState>(
    'un error de edición emite el mensaje estable correspondiente',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      ),
    ),
    act: (bloc) => bloc.add(MovementUpdated(expense)),
    expect: () => [const MovementsFailure(MovementsBloc.updateFailureMessage)],
  );

  test('MovementUpdated compara su carga útil por valor', () {
    expect(MovementUpdated(expense), MovementUpdated(expense.copyWith()));
    expect(
      MovementUpdated(expense),
      isNot(MovementUpdated(expense.copyWith(amount: 35))),
    );
  });
}
