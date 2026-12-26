import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'dashboard_calculator_test.dart'
    show dashboardMovement, dashboardSummary;

void main() {
  test(
    'filtro de fechas sin coincidencias deja indicadores y todas las series vacíos',
    () {
      final data = DashboardCalculator.build(
        dashboardSummary,
        filter: DashboardFilter(
          from: DateTime(2040, 1, 1),
          to: DateTime(2040, 1, 31),
        ),
      );
      expect(data.isEmpty, isTrue);
      expect([data.income, data.expenses, data.balance], [0, 0, 0]);
      expect(data.byCategory, isEmpty);
      expect(data.byMonth, isEmpty);
      expect(data.byDay, isEmpty);
      expect(dashboardSummary.movements, hasLength(5));
    },
  );
  test(
    'egresos superiores a ingresos mantienen magnitudes positivas y saldo negativo',
    () {
      final date = DateTime(2026, 12, 14);
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            dashboardMovement('income', 20, MovementType.income, date, 'Beca'),
            dashboardMovement(
              'expense',
              70,
              MovementType.expense,
              date,
              'Alimentos',
            ),
          ],
        ),
      );
      expect(data.income, 20);
      expect(data.expenses, 70);
      expect(data.balance, -50);
      expect(data.byMonth.single.expenses, 70);
      expect(data.byCategory.every((c) => c.total > 0), isTrue);
      expect(data.byDay.single.balance, -50);
    },
  );
}
