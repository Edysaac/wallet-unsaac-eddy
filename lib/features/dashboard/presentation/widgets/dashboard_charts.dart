import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import '../../domain/entities/dashboard_data.dart';

class DashboardCategoryChart extends StatelessWidget {
  const DashboardCategoryChart({super.key, required this.data});
  final DashboardData data;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = [
      scheme.primary,
      scheme.tertiary,
      scheme.secondary,
      scheme.error,
      scheme.primaryContainer,
      scheme.tertiaryContainer,
      scheme.secondaryContainer,
    ];
    final total = data.byCategory.fold(0.0, (sum, e) => sum + e.total);
    return DashboardChartFrame(
      title: 'Distribución por categoría',
      children: [
        const Text(
          'Importes de los movimientos seleccionados, sin compensar ingresos y egresos.',
        ),
        const SizedBox(height: 16),
        if (total <= 0)
          const Text('No hay datos para estos filtros.')
        else ...[
          SizedBox(
            height: 210,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 42,
                sectionsSpace: 2,
                sections: [
                  for (var i = 0; i < data.byCategory.length; i++)
                    PieChartSectionData(
                      value: data.byCategory[i].total,
                      color: colors[i % colors.length],
                      radius: 60,
                      showTitle: data.byCategory[i].total / total >= 0.08,
                      title:
                          '${(data.byCategory[i].total / total * 100).round()}%',
                      titleStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color:
                            ThemeData.estimateBrightnessForColor(
                                  colors[i % colors.length],
                                ) ==
                                Brightness.dark
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < data.byCategory.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Icon(
                      Icons.circle,
                      size: 12,
                      color: colors[i % colors.length],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(data.byCategory[i].category)),
                  const SizedBox(width: 8),
                  Text(MoneyFormat.soles(data.byCategory[i].total)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class DashboardMonthlyChart extends StatelessWidget {
  const DashboardMonthlyChart({super.key, required this.data});
  final DashboardData data;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxValue = data.byMonth.fold(
      0.0,
      (value, month) => math.max(value, math.max(month.income, month.expenses)),
    );
    final maxY = maxValue <= 0 ? 1.0 : maxValue * 1.25;
    return DashboardChartFrame(
      title: 'Ingresos y egresos por mes',
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _legend(scheme.primary, 'Ingresos'),
            _legend(scheme.error, 'Egresos'),
          ],
        ),
        const SizedBox(height: 20),
        if (data.byMonth.isEmpty)
          const Text('No hay datos para estos filtros.')
        else
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: math.max(
                  constraints.maxWidth,
                  70.0 * data.byMonth.length + 48,
                ),
                height: 245,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: maxY / 4,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: scheme.outlineVariant, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 48,
                          interval: maxY / 4,
                          getTitlesWidget: (value, _) => Text(
                            value >= 1000
                                ? '${(value / 1000).toStringAsFixed(1)}k'
                                : value.toStringAsFixed(value < 10 ? 1 : 0),
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          interval: 1,
                          getTitlesWidget: (value, _) {
                            final i = value.toInt();
                            if (i < 0 ||
                                i >= data.byMonth.length ||
                                i != value) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                data.byMonth[i].label,
                                style: const TextStyle(fontSize: 11),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < data.byMonth.length; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 5,
                          barRods: [
                            BarChartRodData(
                              toY: data.byMonth[i].income,
                              color: scheme.primary,
                              width: 12,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            BarChartRodData(
                              toY: data.byMonth[i].expenses,
                              color: scheme.error,
                              width: 12,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (data.byMonth.isNotEmpty) ...[
          const SizedBox(height: 12),
          // Equivalente textual: valores exactos y accesibles sin depender de colores.
          for (final month in data.byMonth)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${month.label}: ingresos ${MoneyFormat.soles(month.income)} · egresos ${MoneyFormat.soles(month.expenses)}',
              ),
            ),
        ],
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 12, color: color),
      const SizedBox(width: 6),
      Text(label),
    ],
  );
}

class DashboardBalanceChart extends StatelessWidget {
  const DashboardBalanceChart({super.key, required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = data.byDay;
    if (days.isEmpty) {
      return const DashboardChartFrame(
        title: 'Saldo acumulado por día',
        children: [Text('No hay movimientos para calcular el saldo diario.')],
      );
    }
    final first = days.first.date;
    final spots = [
      for (final day in days)
        FlSpot(day.date.difference(first).inDays.toDouble(), day.balance),
    ];
    final low = days.fold(0.0, (value, day) => math.min(value, day.balance));
    final high = days.fold(0.0, (value, day) => math.max(value, day.balance));
    final margin = high == low ? 1.0 : (high - low) * 0.15;
    final maxX = math.max(1.0, spots.last.x);
    return DashboardChartFrame(
      title: 'Saldo acumulado por día',
      children: [
        const Text(
          'Acumulado desde cero con los filtros seleccionados; no es el saldo histórico anterior al período. '
          'Cada punto corresponde al cierre de un día con movimientos.',
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 245,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
              minY: low - margin,
              maxY: high + margin,
              gridData: const FlGridData(drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (value, _) => Text(
                      value.abs() >= 1000
                          ? '${(value / 1000).toStringAsFixed(1)}k'
                          : value.toStringAsFixed(0),
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    interval: math.max(1.0, (maxX / 3).ceilToDouble()),
                    getTitlesWidget: (value, _) {
                      final date = first.add(Duration(days: value.round()));
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '${date.day}/${date.month}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touched) => [
                    for (final spot in touched)
                      LineTooltipItem(
                        '${formatShortDate(days[spot.spotIndex].date)}\n${MoneyFormat.soles(spot.y)}',
                        TextStyle(color: scheme.onInverseSurface),
                      ),
                  ],
                  getTooltipColor: (_) => scheme.inverseSurface,
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: false,
                  isStepLineChart: true,
                  lineChartStepData: const LineChartStepData(
                    stepDirection: LineChartStepData.stepDirectionForward,
                  ),
                  color: scheme.primary,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final day in days)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${formatShortDate(day.date)}: saldo ${MoneyFormat.soles(day.balance)}',
            ),
          ),
      ],
    );
  }
}

class DashboardChartFrame extends StatelessWidget {
  const DashboardChartFrame({
    super.key,
    required this.title,
    required this.children,
  });
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    ),
  );
}
