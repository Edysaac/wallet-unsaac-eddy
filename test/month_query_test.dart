import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement movement(String id, DateTime date) => Movement(
  id: id,
  title: id,
  category: 'Prueba',
  amount: 10,
  type: MovementType.income,
  date: date,
);

void main() {
  test('incluye inicio, excluye siguiente mes y ordena descendente', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        movement('start', DateTime(2026, 12)),
        movement('before', DateTime(2026, 11, 30, 23, 59, 59)),
        movement('end', DateTime(2026, 12, 31, 23, 59, 59, 999, 999)),
        movement('next', DateTime(2027, 1)),
      ],
    );
    final summary = await repository
        .watchMonth(DateTime(2026, 12, 15, 18))
        .first;
    expect(summary.movements.map((m) => m.id), ['end', 'start']);
    expect(summary.balance, 20);
    expect(() => summary.movements.clear(), throwsUnsupportedError);
    await repository.dispose();
  });
  test('mes vacío y cambios externos mantienen el filtro reactivo', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    final iterator = StreamIterator(repository.watchMonth(DateTime(2026, 2)));
    await iterator.moveNext();
    expect(iterator.current.isEmpty, true);
    await repository.addMovement(movement('other', DateTime(2026, 3)));
    await iterator.moveNext();
    expect(iterator.current.isEmpty, true);
    await repository.addMovement(movement('inside', DateTime(2026, 2, 28)));
    await iterator.moveNext();
    expect(iterator.current.movements.single.id, 'inside');
    await iterator.cancel();
    await repository.dispose();
  });
  test('UTC y febrero bisiesto conservan límites del calendario', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        movement('leap', DateTime.utc(2024, 2, 29, 23, 59)),
        movement('march', DateTime.utc(2024, 3)),
      ],
    );
    final summary = await repository.watchMonth(DateTime.utc(2024, 2)).first;
    expect(summary.movements.single.id, 'leap');
    await repository.dispose();
  });
}
