import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import '../../domain/entities/wallet_summary.dart';

class MonthSummaryDialog extends StatelessWidget {
  const MonthSummaryDialog({
    super.key,
    required this.month,
    required this.summaries,
    required this.hideAmounts,
  });
  final DateTime month;
  final Stream<WalletSummary> summaries;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      'Movimientos ${month.month.toString().padLeft(2, '0')}/${month.year}',
    ),
    content: SizedBox(
      width: 360,
      height: 320,
      child: StreamBuilder<WalletSummary>(
        stream: summaries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo consultar el mes.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final summary = snapshot.data!;
          return ListView(
            children: [
              Text(
                'Saldo del mes: ${hideAmounts ? '••••••' : MoneyFormat.soles(summary.balance)}',
              ),
              Text('${summary.movements.length} movimientos'),
              if (summary.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text('No hay movimientos en este mes.'),
                ),
              for (final movement in summary.movements)
                ListTile(
                  title: Text(movement.title),
                  subtitle: Text(formatShortDate(movement.date)),
                  trailing: Text(
                    hideAmounts
                        ? '••••••'
                        : MoneyFormat.soles(movement.signedAmount),
                  ),
                ),
            ],
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cerrar'),
      ),
    ],
  );
}
