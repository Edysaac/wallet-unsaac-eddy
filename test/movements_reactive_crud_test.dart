import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  test(
    'Bloc reactivo completa alta edición y baja manteniendo ID y saldo',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      );
      final bloc = MovementsBloc(repository: repository, reactive: true);
      final movement = Movement(
        id: 'cycle',
        title: 'Beca',
        category: 'Estudios',
        amount: 150,
        type: MovementType.income,
        date: DateTime(2026, 12, 6),
      );
      try {
        var next = bloc.stream.firstWhere((state) => state is MovementsReady);
        bloc.add(const MovementsStarted());
        await next;
        next = bloc.stream.firstWhere(
          (state) => state is MovementsReady && state.summary.balance == 150,
        );
        bloc.add(MovementAdded(movement));
        await next;
        next = bloc.stream.firstWhere(
          (state) => state is MovementsReady && state.summary.balance == 175,
        );
        bloc.add(
          MovementUpdated(
            movement.copyWith(amount: 175, title: 'Beca actualizada'),
          ),
        );
        final edited = await next as MovementsReady;
        expect(edited.summary.movements.single.id, movement.id);
        next = bloc.stream.firstWhere(
          (state) => state is MovementsReady && state.summary.isEmpty,
        );
        bloc.add(MovementRemoved(movement.id));
        await next;
        expect(
          (await repository.watchDeleted().first).movements.single.id,
          movement.id,
        );
      } finally {
        await bloc.close();
        await repository.dispose();
      }
    },
  );
}
