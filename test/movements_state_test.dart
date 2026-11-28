import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

Movement movement({String title = 'Beca', DateTime? date}) => Movement(
  id: 'tx-001',
  title: title,
  category: 'Estudios',
  amount: 100,
  type: MovementType.income,
  date: date ?? DateTime(2026, 11, 1),
);

void main() {
  test('Movement compara todos sus valores, incluida la fecha', () {
    expect(movement(), movement());
    expect(movement(), isNot(movement(date: DateTime(2026, 11, 2))));
  });

  test('WalletSummary compara el contenido de listas diferentes', () {
    final first = WalletSummary(movements: [movement()]);
    final second = WalletSummary(movements: [movement()]);
    expect(first, second);
    expect(first.hashCode, second.hashCode);
  });

  test(
    'Ready compara resúmenes equivalentes y detecta un movimiento distinto',
    () {
      final state = MovementsReady(WalletSummary(movements: [movement()]));
      expect(state, MovementsReady(WalletSummary(movements: [movement()])));
      expect(
        state,
        isNot(
          MovementsReady(WalletSummary(movements: [movement(title: 'Sueldo')])),
        ),
      );
    },
  );

  test('los estados sin carga útil comparan por tipo', () {
    expect(const MovementsInitial(), const MovementsInitial());
    expect(const MovementsLoading(), const MovementsLoading());
    expect(const MovementsInitial(), isNot(const MovementsLoading()));
  });

  test('Failure compara por mensaje', () {
    expect(const MovementsFailure('Error'), const MovementsFailure('Error'));
    expect(
      const MovementsFailure('Error'),
      isNot(const MovementsFailure('Otro')),
    );
  });
}
