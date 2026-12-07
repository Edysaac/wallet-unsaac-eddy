import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

class ControlledRepository extends InMemoryWalletRepository {
  ControlledRepository(Movement movement)
    : super(latency: Duration.zero, movements: [movement]);
  final completion = Completer<void>();
  bool fail = false;
  int calls = 0;
  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    calls++;
    await completion.future;
    if (fail) throw Exception('Fallo controlado');
    return super.updateMovement(movement);
  }
}

void main() {
  final original = Movement(
    id: 'edit',
    title: 'Original',
    category: 'Estudios',
    amount: 100,
    type: MovementType.income,
    date: DateTime(2026, 12, 6),
  );
  Future<void> start(MovementsBloc bloc) async {
    final ready = bloc.stream.firstWhere((s) => s is MovementsReady);
    bloc.add(const MovementsStarted());
    await ready;
  }

  test(
    'muestra edición antes de completar la escritura y revierte al fallar',
    () async {
      final repo = ControlledRepository(original)..fail = true;
      final bloc = MovementsBloc(repository: repo, reactive: true);
      await start(bloc);
      final saving = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.isSaving,
      );
      bloc.add(
        MovementUpdated(original.copyWith(title: 'Optimista', amount: 200)),
      );
      final optimistic = await saving as MovementsReady;
      expect(optimistic.summary.balance, 200);
      expect((await repo.loadSummary()).balance, 100);
      final failed = bloc.stream.firstWhere((s) => s is MovementsFailure);
      repo.completion.complete();
      final rollback = (await failed as MovementsFailure).previousReady!;
      expect(rollback.summary.movements.single, original);
      expect(rollback.isSaving, isFalse);
      await bloc.close();
      await repo.dispose();
    },
  );
  test('confirmación conserva edición y retira indicador', () async {
    final repo = ControlledRepository(original);
    final bloc = MovementsBloc(repository: repo, reactive: true);
    await start(bloc);
    final saving = bloc.stream.firstWhere(
      (s) => s is MovementsReady && s.isSaving,
    );
    bloc.add(MovementUpdated(original.copyWith(amount: 200)));
    await saving;
    final saved = bloc.stream.firstWhere(
      (s) => s is MovementsReady && !s.isSaving && s.summary.balance == 200,
    );
    repo.completion.complete();
    await saved;
    expect((await repo.loadSummary()).balance, 200);
    await bloc.close();
    await repo.dispose();
  });
  test(
    'rollback conserva un movimiento externo confirmado durante la espera',
    () async {
      final repo = ControlledRepository(original)..fail = true;
      final bloc = MovementsBloc(repository: repo, reactive: true);
      await start(bloc);
      final saving = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.isSaving,
      );
      bloc.add(MovementUpdated(original.copyWith(amount: 200)));
      await saving;
      final observed = bloc.stream.firstWhere(
        (s) => s is MovementsReady && s.summary.movements.length == 2,
      );
      await repo.addMovement(
        Movement(
          id: 'external',
          title: 'Externo',
          category: '',
          amount: 50,
          type: MovementType.income,
          date: original.date,
        ),
      );
      await observed;
      final failed = bloc.stream.firstWhere((s) => s is MovementsFailure);
      repo.completion.complete();
      final rollback = (await failed as MovementsFailure).previousReady!;
      expect(rollback.summary.balance, 150);
      expect(rollback.summary.movements.first, original);
      await bloc.close();
      await repo.dispose();
    },
  );
}
