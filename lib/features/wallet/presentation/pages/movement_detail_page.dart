import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import '../blocs/movements/movements_bloc.dart';
import '../blocs/movements/movements_state.dart';
import '../blocs/movements/movements_event.dart';
import '../cubit/privacy_cubit.dart';

class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.id});
  final String id;
  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.homeName);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Detalle del movimiento'),
      leading: BackButton(onPressed: () => _back(context)),
    ),
    body: BlocBuilder<MovementsBloc, MovementsState>(
      builder: (context, state) {
        final ready = switch (state) {
          MovementsReady() => state,
          MovementsFailure(:final previousReady) => previousReady,
          _ => null,
        };
        if (state is MovementsInitial || state is MovementsLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ready == null) {
          return Center(
            child: FilledButton(
              onPressed: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
              child: const Text('Reintentar carga'),
            ),
          );
        }
        final movement = ready.summary.movements
            .where((m) => m.id == id)
            .firstOrNull;
        if (movement == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Movimiento no encontrado'),
                TextButton(
                  onPressed: () => _back(context),
                  child: const Text('Volver a la billetera'),
                ),
              ],
            ),
          );
        }
        final hidden = context.watch<PrivacyCubit>().state.hidden;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              movement.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            ListTile(
              title: const Text('Identificador'),
              subtitle: Text(movement.id),
            ),
            ListTile(
              title: const Text('Categoría'),
              subtitle: Text(movement.category),
            ),
            ListTile(
              title: const Text('Tipo'),
              subtitle: Text(movement.isIncome ? 'Ingreso' : 'Egreso'),
            ),
            ListTile(
              title: const Text('Monto'),
              subtitle: Text(
                hidden ? '••••••' : MoneyFormat.soles(movement.amount),
              ),
            ),
            ListTile(
              title: const Text('Fecha'),
              subtitle: Text(formatShortDate(movement.date)),
            ),
          ],
        );
      },
    ),
  );
}
