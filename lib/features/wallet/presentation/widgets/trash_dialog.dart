import 'package:flutter/material.dart';
import '../../domain/entities/wallet_summary.dart';

class TrashDialog extends StatelessWidget {
  const TrashDialog({super.key, required this.summaries});
  final Stream<WalletSummary> summaries;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Papelera'),
    content: SizedBox(
      width: 360,
      height: 320,
      child: StreamBuilder<WalletSummary>(
        stream: summaries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('No se pudo cargar la papelera.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final movements = snapshot.data!.movements;
          if (movements.isEmpty) {
            return const Text('La papelera está vacía.');
          }
          return ListView(
            children: [
              for (final movement in movements)
                ListTile(
                  title: Text(movement.title),
                  subtitle: Text('ID: ${movement.id}'),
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
