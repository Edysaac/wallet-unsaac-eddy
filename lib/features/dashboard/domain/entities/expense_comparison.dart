import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Compara meses calendario completos, independientemente del filtro del panel.
class ExpenseComparison extends Equatable {
  const ExpenseComparison({
    required this.month,
    required this.current,
    required this.previous,
  });
  final DateTime month;
  final double current;
  final double previous;
  DateTime get previousMonth => DateTime(month.year, month.month - 1);
  double? get percentage => previous == 0
      ? (current == 0 ? 0 : null)
      : (current - previous) / previous * 100;

  static ExpenseComparison calculate(WalletSummary summary, {DateTime? month}) {
    // Sin fecha final, se utiliza el mes más reciente con actividad, no el reloj.
    var reference = month;
    if (reference == null) {
      for (final movement in summary.movements) {
        if (movement.deletedAt == null &&
            (reference == null || movement.date.isAfter(reference))) {
          reference = movement.date;
        }
      }
    }
    final target = reference == null
        ? DateTime(1970)
        : DateTime(reference.year, reference.month);
    final previousMonth = DateTime(target.year, target.month - 1);
    var current = 0.0;
    var previous = 0.0;
    for (final movement in summary.movements) {
      if (movement.deletedAt != null || movement.isIncome) continue;
      final date = movement.date;
      if (date.year == target.year && date.month == target.month) {
        current += movement.amount;
      }
      if (date.year == previousMonth.year &&
          date.month == previousMonth.month) {
        previous += movement.amount;
      }
    }
    return ExpenseComparison(
      month: target,
      current: current,
      previous: previous,
    );
  }

  @override
  List<Object?> get props => [month, current, previous];
}
