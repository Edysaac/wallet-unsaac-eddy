import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement dashboardMovement(
  String id,
  double amount,
  MovementType type,
  DateTime date,
  String category,
) => Movement(
  id: id,
  title: 'Movimiento $id',
  category: category,
  amount: amount,
  type: type,
  date: date,
);
final dashboardSummary = WalletSummary(
  movements: [
    dashboardMovement(
      '1',
      1200,
      MovementType.income,
      DateTime(2026, 11, 2),
      'Trabajo',
    ),
    dashboardMovement(
      '2',
      450,
      MovementType.income,
      DateTime(2026, 11, 3),
      'Beca',
    ),
    dashboardMovement(
      '3',
      200,
      MovementType.expense,
      DateTime(2026, 11, 4),
      'Educación',
    ),
    dashboardMovement(
      '4',
      50,
      MovementType.expense,
      DateTime(2026, 11, 5),
      'Transporte',
    ),
    dashboardMovement(
      '5',
      300,
      MovementType.expense,
      DateTime(2026, 12, 1),
      'Educación',
    ),
  ],
);

void main() {
  test(
    'saldo diario agrupa horas, ordena fechas y acumula ingresos menos egresos',
    () {
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            dashboardMovement(
              '3',
              80,
              MovementType.expense,
              DateTime(2027, 1, 2),
              'Gasto',
            ),
            dashboardMovement(
              '1',
              100,
              MovementType.income,
              DateTime(2026, 12, 31, 23),
              'Ingreso',
            ),
            dashboardMovement(
              '2',
              30,
              MovementType.expense,
              DateTime(2026, 12, 31, 1),
              'Gasto',
            ),
            dashboardMovement(
              '4',
              20,
              MovementType.income,
              DateTime(2027, 1, 4),
              'Ingreso',
            ),
          ],
        ),
      );
      expect(data.byDay.map((e) => e.date), [
        DateTime.utc(2026, 12, 31),
        DateTime.utc(2027, 1, 2),
        DateTime.utc(2027, 1, 4),
      ]);
      expect(data.byDay.map((e) => e.balance), [70, -10, 10]);
      expect(data.byDay.last.balance, data.balance);
      expect(() => data.byDay.clear(), throwsUnsupportedError);
    },
  );
  test('serie diaria aplica tipo, rango y papelera antes de acumular', () {
    final data = DashboardCalculator.build(
      WalletSummary(
        movements: [
          ...dashboardSummary.movements,
          dashboardSummary.movements.last.copyWith(
            deletedAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
      filter: DashboardFilter(
        type: MovementType.expense,
        from: DateTime(2026, 11, 4),
        to: DateTime(2026, 11, 5),
      ),
    );
    expect(data.byDay.map((e) => e.balance), [-200, -250]);
    expect(data.byDay.last.balance, data.balance);
    expect(
      DashboardCalculator.build(
        dashboardSummary,
        filter: DashboardFilter(from: DateTime(2030)),
      ).byDay,
      isEmpty,
    );
  });
  test('indicadores y categorías se calculan sobre los mismos movimientos', () {
    final data = DashboardCalculator.build(dashboardSummary);
    expect(data.income, 1650);
    expect(data.expenses, 550);
    expect(data.balance, 1100);
    expect(data.movementCount, 5);
    expect(data.byCategory.map((e) => e.category), [
      'Trabajo',
      'Educación',
      'Beca',
      'Transporte',
    ]);
    expect(data.byCategory[1].total, 500);
    expect(data.byCategory[1].count, 2);
    expect(
      data.byCategory.fold(0.0, (sum, e) => sum + e.total),
      data.income + data.expenses,
    );
  });
  test('meses se ordenan por año y mes, no por etiquetas alfabéticas', () {
    final data = DashboardCalculator.build(
      WalletSummary(
        movements: [
          ...dashboardSummary.movements.reversed,
          dashboardMovement(
            'old',
            10,
            MovementType.income,
            DateTime(2025, 12, 31),
            'Extra',
          ),
          dashboardMovement(
            'next',
            20,
            MovementType.expense,
            DateTime(2027, 1, 1),
            'Extra',
          ),
        ],
      ),
    );
    expect(data.byMonth.map((e) => e.label), [
      'dic 25',
      'nov 26',
      'dic 26',
      'ene 27',
    ]);
    expect(data.byMonth[1].income, 1650);
    expect(data.byMonth[1].expenses, 250);
    expect(data.byMonth[2].expenses, 300);
  });
  test('filtra por tipo antes de sumar y agrupar', () {
    final data = DashboardCalculator.build(
      dashboardSummary,
      filter: const DashboardFilter(type: MovementType.expense),
    );
    expect(data.income, 0);
    expect(data.expenses, 550);
    expect(data.balance, -550);
    expect(data.movementCount, 3);
    expect(data.byCategory.map((e) => e.category), ['Educación', 'Transporte']);
    expect(data.byMonth.every((e) => e.income == 0), isTrue);
  });
  test('rango incluye completo el día final y excluye el siguiente', () {
    final data = DashboardCalculator.build(
      WalletSummary(
        movements: [
          dashboardMovement(
            'before',
            99,
            MovementType.income,
            DateTime(2026, 10, 31, 23, 59),
            'Fuera',
          ),
          dashboardMovement(
            'start',
            10,
            MovementType.income,
            DateTime(2026, 11, 1),
            'Dentro',
          ),
          dashboardMovement(
            'end',
            3,
            MovementType.expense,
            DateTime(2026, 11, 30, 23, 59, 59, 999, 999),
            'Dentro',
          ),
          dashboardMovement(
            'after',
            99,
            MovementType.income,
            DateTime(2026, 12, 1),
            'Fuera',
          ),
        ],
      ),
      filter: DashboardFilter(
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      ),
    );
    expect(data.movementCount, 2);
    expect(data.balance, 7);
    expect(data.byCategory.single.category, 'Dentro');
  });
  test('tipo y fechas se combinan; un filtro vacío no altera la fuente', () {
    final data = DashboardCalculator.build(
      dashboardSummary,
      filter: DashboardFilter(
        type: MovementType.expense,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      ),
    );
    expect(data.expenses, 250);
    expect(data.movementCount, 2);
    expect(data.byMonth.single.label, 'nov 26');
    final empty = DashboardCalculator.build(
      dashboardSummary,
      filter: DashboardFilter(from: DateTime(2030)),
    );
    expect(empty.isEmpty, isTrue);
    expect(empty.byCategory, isEmpty);
    expect(empty.byMonth, isEmpty);
    expect(dashboardSummary.movements, hasLength(5));
    expect(dashboardSummary.balance, 1100);
  });
  test('papelera nunca participa aunque llegue en el resumen', () {
    final data = DashboardCalculator.build(
      WalletSummary(
        movements: [
          dashboardSummary.movements.first,
          dashboardSummary.movements.last.copyWith(
            deletedAt: DateTime(2026, 12, 2),
          ),
        ],
      ),
    );
    expect(data.movementCount, 1);
    expect(data.expenses, 0);
    expect(data.balance, 1200);
  });
  test('categoría vacía se normaliza y los empates tienen orden estable', () {
    final data = DashboardCalculator.build(
      WalletSummary(
        movements: [
          dashboardMovement(
            '1',
            10,
            MovementType.income,
            DateTime(2026),
            '   ',
          ),
          dashboardMovement(
            '2',
            10,
            MovementType.income,
            DateTime(2026),
            ' Beca ',
          ),
          dashboardMovement(
            '3',
            10,
            MovementType.income,
            DateTime(2026),
            'Beca',
          ),
          dashboardMovement('4', 10, MovementType.expense, DateTime(2026), 'A'),
        ],
      ),
    );
    expect(data.byCategory.map((e) => e.category), [
      'Beca',
      'A',
      'Sin categoría',
    ]);
    expect(data.byCategory.first.count, 2);
    expect(() => data.byCategory.clear(), throwsUnsupportedError);
    expect(() => data.byMonth.clear(), throwsUnsupportedError);
  });
  test('resumen vacío produce indicadores cero y listas vacías', () {
    final data = DashboardCalculator.build(const WalletSummary(movements: []));
    expect(data.isEmpty, isTrue);
    expect(data.income, 0);
    expect(data.expenses, 0);
    expect(data.balance, 0);
    expect(data.byCategory, isEmpty);
    expect(data.byMonth, isEmpty);
  });
  test('restablecer fechas o tipo no elimina el otro filtro', () {
    final filter = DashboardFilter(
      type: MovementType.expense,
      from: DateTime(2026, 11, 1),
      to: DateTime(2026, 11, 30),
    );
    expect(
      filter.copyWith(clearRange: true),
      const DashboardFilter(type: MovementType.expense),
    );
    expect(filter.copyWith(clearType: true).from, filter.from);
    expect(filter.copyWith(clearType: true).type, isNull);
    expect(
      DashboardCalculator.build(
        dashboardSummary,
        filter: filter.copyWith(clearRange: true),
      ).expenses,
      550,
    );
  });
}
