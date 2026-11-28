import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final movement = Movement(
    id: 'test',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );

  test(
    'copia la semilla y entrega snapshots inmutables e independientes',
    () async {
      final seed = [movement];
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: seed,
      );
      final original = await repository.loadSummary();
      seed.clear();
      expect((await repository.loadSummary()).movements, [movement]);
      expect(() => original.movements.clear(), throwsUnsupportedError);
      final cleared = await repository.clearMovements();
      expect(cleared.isEmpty, isTrue);
      expect(original.movements, [movement]);
    },
  );

  test(
    'las mutaciones no contaminan los datos demo de otra instancia',
    () async {
      final first = InMemoryWalletRepository(latency: Duration.zero);
      await first.clearMovements();
      final added = await first.addMovement(movement);
      expect(added.movements, [movement]);
      expect((await first.removeMovement('test')).isEmpty, isTrue);
      final second = InMemoryWalletRepository(latency: Duration.zero);
      expect((await second.loadSummary()).movements, hasLength(7));
    },
  );

  test(
    'el repositorio en memoria entrega los movimientos de demostración',
    () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);

      final summary = await repository.loadSummary();

      expect(summary.movements, hasLength(7));
      expect(summary.income, 1770);
      expect(summary.expenses, 495.40);
      expect(summary.balance, closeTo(1274.60, 0.001));
    },
  );
}
