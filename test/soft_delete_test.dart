import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final movement = Movement(
    id: 'retained',
    title: 'Ingreso',
    category: 'Prueba',
    amount: 150,
    type: MovementType.income,
    date: DateTime(2026, 12, 6),
  );
  test(
    'eliminar oculta del resumen y mes, conservando ID y datos en papelera',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [movement],
      );
      await repository.softDelete(movement.id);
      expect((await repository.watchSummary().first).isEmpty, true);
      expect((await repository.watchMonth(movement.date).first).isEmpty, true);
      final deleted = (await repository.watchDeleted().first).movements.single;
      expect(deleted.id, movement.id);
      expect(deleted.title, movement.title);
      expect(deleted.amount, movement.amount);
      expect(deleted.deletedAt, isNotNull);
      await repository.softDelete(movement.id);
      expect((await repository.watchDeleted().first).movements.single, deleted);
      expect(
        MovementFirestoreMapper.fromMap(
          deleted.id,
          MovementFirestoreMapper.toMap(deleted),
        ),
        deleted,
      );
      await repository.dispose();
    },
  );
  test('documentos anteriores sin deletedAt siguen activos', () {
    final data = MovementFirestoreMapper.toMap(movement)..remove('deletedAt');
    expect(MovementFirestoreMapper.fromMap(movement.id, data), movement);
  });
  test(
    'vaciar traslada todos a la papelera y no cambia las fechas ya marcadas',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [movement],
      );
      await repository.clearMovements();
      final deleted = (await repository.watchDeleted().first).movements.single;
      await repository.clearMovements();
      expect((await repository.loadSummary()).isEmpty, true);
      expect((await repository.watchDeleted().first).movements.single, deleted);
      await repository.dispose();
    },
  );
}
