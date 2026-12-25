import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import '../../domain/entities/expense_comparison.dart';

class ExpenseComparisonCard extends StatelessWidget {
  const ExpenseComparisonCard({
    super.key,
    required this.comparison,
    this.hasMovements = true,
  });
  final ExpenseComparison comparison;
  final bool hasMovements;
  @override
  Widget build(BuildContext context) {
    final percentage = comparison.percentage;
    final increased = percentage == null || percentage > 0;
    final decreased = percentage != null && percentage < 0;
    final scheme = Theme.of(context).colorScheme;
    String month(DateTime date) =>
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Variación mensual de egresos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (!hasMovements)
              const Text('Sin movimientos para comparar meses.')
            else ...[
              Text(
                '${month(comparison.month)} frente a ${month(comparison.previousMonth)}',
              ),
              Text(
                'Actual: ${MoneyFormat.soles(comparison.current)} · Anterior: ${MoneyFormat.soles(comparison.previous)}',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    increased
                        ? Icons.arrow_upward
                        : decreased
                        ? Icons.arrow_downward
                        : Icons.horizontal_rule,
                    color: increased
                        ? scheme.error
                        : decreased
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      percentage == null
                          ? 'Sin base porcentual: el mes anterior no tuvo egresos.'
                          : '${percentage > 0 ? '+' : ''}${percentage.toStringAsFixed(1)} % · ${increased
                                ? 'Aumento'
                                : decreased
                                ? 'Disminución'
                                : 'Sin cambios'}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Compara meses completos, sin aplicar tipo ni recorte de días. Usa el mes de la fecha final elegida; sin ella, el último mes con movimientos.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
