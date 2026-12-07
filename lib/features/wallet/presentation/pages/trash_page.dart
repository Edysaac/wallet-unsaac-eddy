import 'package:flutter/material.dart';
import '../../domain/entities/wallet_summary.dart';
import '../../domain/repositories/wallet_repository.dart';

class TrashPage extends StatefulWidget {
  const TrashPage({
    super.key,
    required this.repository,
    required this.onRestored,
  });
  final WalletRepository repository;
  final VoidCallback onRestored;

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late Stream<WalletSummary> _summaries = widget.repository.watchDeleted();
  String? _restoring;

  Future<void> _restore(String id) async {
    setState(() => _restoring = id);
    try {
      await widget.repository.restoreMovement(id);
      if (!mounted) return;
      widget.onRestored();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Movimiento restaurado.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo restaurar. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _restoring = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Papelera')),
    body: StreamBuilder<WalletSummary>(
      stream: _summaries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No se pudo cargar la papelera.'),
                TextButton(
                  onPressed: () => setState(
                    () => _summaries = widget.repository.watchDeleted(),
                  ),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final movements = snapshot.data!.movements;
        if (movements.isEmpty) {
          return const Center(child: Text('La papelera está vacía.'));
        }
        return ListView.builder(
          itemCount: movements.length,
          itemBuilder: (context, index) {
            final movement = movements[index];
            return ListTile(
              key: ValueKey(movement.id),
              title: Text(movement.title),
              subtitle: Text('ID: ${movement.id}'),
              trailing: _restoring == movement.id
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(),
                    )
                  : TextButton.icon(
                      onPressed: _restoring != null
                          ? null
                          : () => _restore(movement.id),
                      icon: const Icon(Icons.restore),
                      label: const Text('Restaurar'),
                    ),
            );
          },
        );
      },
    ),
  );
}
