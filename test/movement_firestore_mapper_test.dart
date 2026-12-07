import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'dart:async';

void main() {
  final m = Movement(
    id: 'tx',
    title: 'Beca',
    category: 'Estudios',
    amount: 12.5,
    type: MovementType.income,
    date: DateTime(2026, 12, 1),
  );
  test('escribe campos con Timestamp y borrado lógico sin duplicar id', () {
    final data = MovementFirestoreMapper.toMap(m);
    expect(data, {
      'title': 'Beca',
      'category': 'Estudios',
      'amount': 12.5,
      'type': 'income',
      'date': Timestamp.fromDate(m.date),
      'deletedAt': null,
    });
  });
  test('reconstruye movimiento usando el id del documento', () {
    expect(
      MovementFirestoreMapper.fromMap('tx', MovementFirestoreMapper.toMap(m)),
      m,
    );
  });
  test('datos incompletos no impiden leer el resto de la colección', () {
    final restored = MovementFirestoreMapper.fromMap('antiguo', {
      'amount': 'inválido',
    });
    expect(restored.amount, 0);
    expect(restored.title, 'Sin título');
    expect(restored.type, MovementType.expense);
  });
  test(
    'cada suscriptor recibe su estado inicial y las mutaciones siguientes',
    () async {
      final repo = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      );
      final first = StreamIterator(repo.watchSummary());
      expect(await first.moveNext(), true);
      expect(first.current.isEmpty, true);
      await repo.addMovement(m);
      expect(await first.moveNext(), true);
      expect(first.current.movements, [m]);
      final second = StreamIterator(repo.watchSummary());
      expect(await second.moveNext(), true);
      expect(second.current.movements, [m]);
      await repo.clearMovements();
      expect(await second.moveNext(), true);
      expect(second.current.isEmpty, true);
      await first.cancel();
      await second.cancel();
      await repo.dispose();
    },
  );
  test(
    'el Bloc recibe un cambio externo sin evento de alta ni recarga',
    () async {
      final repo = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      );
      final bloc = MovementsBloc(repository: repo, reactive: true);
      final initial = bloc.stream.firstWhere((s) => s is MovementsReady);
      bloc.add(const MovementsStarted());
      await initial;
      final update = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.summary.income == 12.5,
      );
      await repo.addMovement(m);
      await update;
      await bloc.close();
      await repo.dispose();
    },
  );
}
