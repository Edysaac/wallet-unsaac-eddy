import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });
  final String category;
  final double total;
  final int count;
  @override
  List<Object?> get props => [category, total, count];
}

class MonthlyTotal extends Equatable {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.income,
    required this.expenses,
  });
  final int year;
  final int month;
  final double income;
  final double expenses;
  String get label {
    const names = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'set',
      'oct',
      'nov',
      'dic',
    ];
    return '${names[month - 1]} ${year.toString().padLeft(4, '0').substring(2)}';
  }

  @override
  List<Object?> get props => [year, month, income, expenses];
}

class DailyBalance extends Equatable {
  const DailyBalance({required this.date, required this.balance});
  final DateTime date;
  final double balance;
  @override
  List<Object?> get props => [date, balance];
}

class DashboardData extends Equatable {
  DashboardData({
    required this.income,
    required this.expenses,
    required this.balance,
    required List<CategoryTotal> byCategory,
    required List<MonthlyTotal> byMonth,
    List<DailyBalance> byDay = const [],
    required this.movementCount,
  }) : byCategory = List.unmodifiable(byCategory),
       byMonth = List.unmodifiable(byMonth),
       byDay = List.unmodifiable(byDay);
  final double income;
  final double expenses;
  final double balance;
  final List<CategoryTotal> byCategory;
  final List<MonthlyTotal> byMonth;
  final List<DailyBalance> byDay;
  final int movementCount;
  bool get isEmpty => movementCount == 0;
  @override
  List<Object?> get props => [
    income,
    expenses,
    balance,
    byCategory,
    byMonth,
    byDay,
    movementCount,
  ];
}

class DashboardFilter extends Equatable {
  const DashboardFilter({this.type, this.from, this.to});
  final MovementType? type;
  final DateTime? from;
  final DateTime? to;
  DashboardFilter copyWith({
    MovementType? type,
    DateTime? from,
    DateTime? to,
    bool clearType = false,
    bool clearRange = false,
  }) => DashboardFilter(
    type: clearType ? null : type ?? this.type,
    from: clearRange ? null : from ?? this.from,
    to: clearRange ? null : to ?? this.to,
  );
  @override
  List<Object?> get props => [type, from, to];
}

/// Agrega exclusivamente movimientos activos. Rango inclusivo de días de calendario.
/// No depende de Flutter, gráficos, Firestore ni del filtro de la lista de Billetera.
abstract final class DashboardCalculator {
  static int _day(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static DashboardData build(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final from = filter.from == null ? null : _day(filter.from!);
    final to = filter.to == null ? null : _day(filter.to!);
    final categories = <String, (double, int)>{};
    final months = <(int, int), (double, double)>{};
    final days = <int, double>{};
    var income = 0.0;
    var expenses = 0.0;
    var count = 0;
    for (final movement in summary.movements) {
      final day = _day(movement.date);
      if (movement.deletedAt != null ||
          (filter.type != null && movement.type != filter.type) ||
          (from != null && day < from) ||
          (to != null && day > to)) {
        continue;
      }
      count++;
      days[day] =
          (days[day] ?? 0) +
          (movement.isIncome ? movement.amount : -movement.amount);
      if (movement.isIncome) {
        income += movement.amount;
      } else {
        expenses += movement.amount;
      }
      final name = movement.category.trim().isEmpty
          ? 'Sin categoría'
          : movement.category.trim();
      final previous = categories[name] ?? (0.0, 0);
      categories[name] = (previous.$1 + movement.amount, previous.$2 + 1);
      final key = (movement.date.year, movement.date.month);
      final month = months[key] ?? (0.0, 0.0);
      months[key] = (
        month.$1 + (movement.isIncome ? movement.amount : 0),
        month.$2 + (movement.isIncome ? 0 : movement.amount),
      );
    }
    final byCategory =
        categories.entries
            .map(
              (e) => CategoryTotal(
                category: e.key,
                total: e.value.$1,
                count: e.value.$2,
              ),
            )
            .toList()
          ..sort((a, b) {
            final order = b.total.compareTo(a.total);
            return order != 0 ? order : a.category.compareTo(b.category);
          });
    final byMonth =
        months.entries
            .map(
              (e) => MonthlyTotal(
                year: e.key.$1,
                month: e.key.$2,
                income: e.value.$1,
                expenses: e.value.$2,
              ),
            )
            .toList()
          ..sort((a, b) {
            final year = a.year.compareTo(b.year);
            return year != 0 ? year : a.month.compareTo(b.month);
          });
    final orderedDays = days.keys.toList()..sort();
    var accumulated = 0.0;
    final byDay = [
      for (final day in orderedDays)
        DailyBalance(
          date: DateTime.utc(day ~/ 10000, day ~/ 100 % 100, day % 100),
          balance: accumulated += days[day]!,
        ),
    ];
    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      byCategory: byCategory,
      byMonth: byMonth,
      byDay: byDay,
      movementCount: count,
    );
  }
}
