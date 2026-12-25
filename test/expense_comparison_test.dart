import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/expense_comparison.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/expense_comparison_card.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'dashboard_calculator_test.dart'
    show dashboardMovement, dashboardSummary;

void main() {
  test(
    'compara meses completos e ignora ingresos: aumento conocido del 20%',
    () {
      final result = ExpenseComparison.calculate(dashboardSummary);
      expect(result.month, DateTime(2026, 12));
      expect(result.previous, 250);
      expect(result.current, 300);
      expect(result.percentage, 20);
    },
  );
  test('enero compara diciembre del año anterior y excluye papelera', () {
    final previous = dashboardMovement(
      '1',
      200,
      MovementType.expense,
      DateTime(2025, 12, 31),
      'Gasto',
    );
    final current = dashboardMovement(
      '2',
      50,
      MovementType.expense,
      DateTime(2026, 1, 31, 23, 59),
      'Gasto',
    );
    final result = ExpenseComparison.calculate(
      WalletSummary(
        movements: [
          previous,
          current,
          current.copyWith(deletedAt: DateTime(2026, 2)),
        ],
      ),
      month: DateTime(2026, 1, 2),
    );
    expect(result.previousMonth, DateTime(2025, 12));
    expect(result.current, 50);
    expect(result.percentage, -75);
  });
  test('maneja cero anterior, ambos ceros, igualdad y caída total', () {
    ExpenseComparison pair(double current, double previous) =>
        ExpenseComparison(
          month: DateTime(2026, 12),
          current: current,
          previous: previous,
        );
    expect(pair(100, 0).percentage, isNull);
    expect(pair(0, 0).percentage, 0);
    expect(pair(100, 100).percentage, 0);
    expect(pair(0, 100).percentage, -100);
    expect(
      ExpenseComparison.calculate(
        const WalletSummary(movements: []),
      ).percentage,
      0,
    );
  });
  test(
    'mes anterior sin documentos equivale a cero, no al último mes registrado',
    () {
      final result = ExpenseComparison.calculate(
        dashboardSummary,
        month: DateTime(2027, 2),
      );
      expect(result.current, 0);
      expect(result.previous, 0);
      expect(result.percentage, 0);
    },
  );
  testWidgets(
    'tarjeta distingue aumento, disminución, cero y ausencia de base',
    (tester) async {
      Future<void> show(double current, double previous) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ExpenseComparisonCard(
                comparison: ExpenseComparison(
                  month: DateTime(2026, 12),
                  current: current,
                  previous: previous,
                ),
              ),
            ),
          ),
        );
      }

      await show(120, 100);
      expect(find.text('+20.0 % · Aumento'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
      await show(50, 100);
      expect(find.text('-50.0 % · Disminución'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      await show(0, 0);
      expect(find.text('0.0 % · Sin cambios'), findsOneWidget);
      await show(50, 0);
      expect(
        find.text('Sin base porcentual: el mes anterior no tuvo egresos.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
