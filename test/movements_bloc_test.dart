import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  final income = Movement(
    id: 'tx-001',
    title: 'Beca',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  );
  final expense = Movement(
    id: 'tx-002',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 20,
    type: MovementType.expense,
    date: DateTime(2026, 11, 2),
  );
  final added = Movement(
    id: 'tx-003',
    title: 'Almuerzo',
    category: 'Alimentación',
    amount: 10,
    type: MovementType.expense,
    date: DateTime(2026, 11, 3),
  );
  final seed = [income, expense];
  MovementsBloc buildBloc() => MovementsBloc(
    repository: InMemoryWalletRepository(
      latency: Duration.zero,
      movements: seed,
    ),
  );

  test('el estado inicial es MovementsInitial', () async {
    final bloc = buildBloc();
    expect(bloc.state, const MovementsInitial());
    await bloc.close();
  });

  blocTest<MovementsBloc, MovementsState>(
    'emite carga y resumen al iniciar',
    build: buildBloc,
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      MovementsReady(WalletSummary(movements: seed)),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'alta: emite el resumen completo sin Loading y recalcula el saldo',
    build: buildBloc,
    act: (bloc) => bloc.add(MovementAdded(added)),
    expect: () => [
      MovementsReady(WalletSummary(movements: [...seed, added])),
    ],
    verify: (bloc) =>
        expect((bloc.state as MovementsReady).summary.balance, 70),
  );

  blocTest<MovementsBloc, MovementsState>(
    'baja: elimina por identificador y recalcula el saldo',
    build: buildBloc,
    act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
    expect: () => [
      MovementsReady(WalletSummary(movements: [expense])),
    ],
    verify: (bloc) =>
        expect((bloc.state as MovementsReady).summary.balance, -20),
  );

  blocTest<MovementsBloc, MovementsState>(
    'suprime la emisión si se elimina un identificador inexistente',
    build: buildBloc,
    seed: () => MovementsReady(WalletSummary(movements: seed)),
    act: (bloc) => bloc.add(const MovementRemoved('inexistente')),
    expect: () => <MovementsState>[],
  );

  blocTest<MovementsBloc, MovementsState>(
    'vacía el historial y deja el saldo en cero',
    build: buildBloc,
    act: (bloc) => bloc.add(const MovementsCleared()),
    expect: () => [const MovementsReady(WalletSummary(movements: []))],
    verify: (bloc) => expect((bloc.state as MovementsReady).summary.balance, 0),
  );

  blocTest<MovementsBloc, MovementsState>(
    'error de lectura: emite Loading y un mensaje estable',
    build: () => MovementsBloc(repository: _FailingRepository()),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      const MovementsFailure(MovementsBloc.loadFailureMessage),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'error de alta: emite el mensaje de registro sin Loading',
    build: () => MovementsBloc(repository: _FailingRepository()),
    act: (bloc) => bloc.add(MovementAdded(added)),
    expect: () => [const MovementsFailure(MovementsBloc.addFailureMessage)],
  );

  blocTest<MovementsBloc, MovementsState>(
    'error de baja: emite el mensaje de eliminación sin Loading',
    build: () => MovementsBloc(repository: _FailingRepository()),
    act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
    expect: () => [const MovementsFailure(MovementsBloc.removeFailureMessage)],
  );
}

class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> restoreMovement(String id) async =>
      throw Exception('error');

  @override
  Stream<WalletSummary> watchSummary() => Stream.error(Exception());
  @override
  Stream<WalletSummary> watchDeleted() => Stream.error(Exception());
  @override
  Future<WalletSummary> softDelete(String id) => Future.error(Exception());
  @override
  Stream<WalletSummary> watchMonth(DateTime month) => Stream.error(Exception());
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('Sin servicio');
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('Sin servicio');
  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('Sin servicio');
  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('Sin servicio');
  @override
  Future<WalletSummary> clearMovements() async =>
      throw Exception('Sin servicio');
}
