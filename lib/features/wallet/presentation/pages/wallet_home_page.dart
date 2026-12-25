import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/widgets/github_profile_card.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/widgets/air_quality_card.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../widgets/month_summary_dialog.dart';
import 'trash_page.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_profile_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_selector.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';

/// La pantalla traduce estados y envía eventos; los totales viven en el dominio.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus, this.user});

  final FirebaseStatus firebaseStatus;
  final AuthUser? user;

  Future<void> _showMonth(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: 'Selecciona una fecha del mes a consultar',
    );
    if (!context.mounted || date == null) return;
    final summaries = context.read<WalletRepository>().watchMonth(date);
    final hidden = context.read<PrivacyCubit>().state.hidden;
    await showDialog<void>(
      context: context,
      builder: (_) => MonthSummaryDialog(
        month: date,
        summaries: summaries,
        hideAmounts: hidden,
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => EditProfileDialog(initialName: user?.displayName),
  );

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Volverás a la pantalla de acceso.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Vaciar historial?'),
        content: const Text(
          'Todos los movimientos activos se moverán a la papelera.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    context.read<MovementsBloc>().add(const MovementsCleared());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = context.watch<ThemeCubit>().state.mode;
    final name = user?.displayName?.trim();
    final userLabel = name != null && name.isNotEmpty
        ? name
        : user?.email ?? '';

    return BlocConsumer<MovementsBloc, MovementsState>(
      buildWhen: (previous, current) =>
          previous is! MovementsReady ||
          current is! MovementsReady ||
          previous.summary != current.summary ||
          previous.isSaving != current.isSaving,
      listenWhen: (previous, current) =>
          current is MovementsFailure && previous != current,
      listener: (context, state) {
        final failure = state as MovementsFailure;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(failure.message),
              action: SnackBarAction(
                label: 'Reintentar',
                onPressed: () =>
                    context.read<MovementsBloc>().add(const MovementsStarted()),
              ),
            ),
          );
      },
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            children: [
              if (user != null)
                CircleAvatar(
                  radius: 18,
                  child: Text(
                    userLabel.isEmpty
                        ? '?'
                        : userLabel.characters.first.toUpperCase(),
                  ),
                )
              else
                Icon(
                  Icons.account_balance_wallet_rounded,
                  color: theme.colorScheme.primary,
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wallet UNSAAC',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                    if (user != null)
                      Text(
                        userLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Elegir color',
              icon: const Icon(Icons.palette_outlined),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const SeedColorSelector(),
              ),
            ),
            IconButton(
              tooltip: switch (mode) {
                ThemeMode.light => 'Tema actual: claro',
                ThemeMode.dark => 'Tema actual: oscuro',
                ThemeMode.system => 'Tema actual: sistema',
              },
              icon: Icon(switch (mode) {
                ThemeMode.light => Icons.light_mode_outlined,
                ThemeMode.dark => Icons.dark_mode_outlined,
                ThemeMode.system => Icons.brightness_auto_outlined,
              }),
              onPressed: () => context.read<ThemeCubit>().toggle(),
            ),
            PopupMenuButton<String>(
              tooltip: 'Opciones del historial',
              onSelected: (value) => switch (value) {
                'trash' => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => TrashPage(
                      repository: context.read<WalletRepository>(),
                      onRestored: () => context.read<MovementsBloc>().add(
                        const MovementsStarted(),
                      ),
                    ),
                  ),
                ),
                'month' => _showMonth(context),
                'logout' => _confirmLogout(context),
                'profile' => _editProfile(context),
                _ => _confirmClear(context),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'trash', child: Text('Papelera')),
                PopupMenuItem(value: 'month', child: Text('Consultar mes')),
                PopupMenuItem(value: 'clear', child: Text('Vaciar historial')),
                PopupMenuItem(value: 'profile', child: Text('Editar perfil')),
                PopupMenuItem(value: 'logout', child: Text('Cerrar sesión')),
              ],
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: BlocBuilder<MovementsBloc, MovementsState>(
          // El selector de la lista atiende los cambios exclusivos de filtro.
          buildWhen: (previous, current) =>
              previous is! MovementsReady ||
              current is! MovementsReady ||
              previous.summary != current.summary ||
              previous.isSaving != current.isSaving,
          builder: (context, state) => switch (state) {
            MovementsInitial() || MovementsLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            MovementsFailure(:final message, :final previousReady) =>
              previousReady == null
                  ? _ErrorView(
                      message: message,
                      onRetry: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        context.read<MovementsBloc>().add(
                          const MovementsStarted(),
                        );
                      },
                    )
                  : _MovementsView(
                      summary: previousReady.summary,
                      firebaseStatus: firebaseStatus,
                      isSaving: previousReady.isSaving,
                    ),
            MovementsReady(:final summary, :final isSaving) => _MovementsView(
              summary: summary,
              firebaseStatus: firebaseStatus,
              isSaving: isSaving,
            ),
          },
        ),
      ),
    );
  }
}

class _MovementsView extends StatelessWidget {
  const _MovementsView({
    required this.summary,
    required this.firebaseStatus,
    required this.isSaving,
  });

  final WalletSummary summary;
  final FirebaseStatus firebaseStatus;
  final bool isSaving;

  Future<void> _editMovement(BuildContext context, Movement movement) async {
    final edited = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => MovementFormSheet(movement: movement),
    );
    if (!context.mounted || edited == null) return;
    context.read<MovementsBloc>().add(MovementUpdated(edited));
  }

  Future<void> _addMovement(BuildContext context, MovementType type) async {
    final movement = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => MovementFormSheet(initialType: type),
    );
    if (context.mounted && movement != null) {
      context.read<MovementsBloc>().add(MovementAdded(movement));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) => RefreshIndicator(
        onRefresh: () async {
          final bloc = context.read<MovementsBloc>();
          final completed = bloc.stream.firstWhere(
            (state) => state is MovementsReady || state is MovementsFailure,
          );
          bloc.add(const MovementsStarted());
          await completed;
        },
        child: _MovementsList(
          hideAmounts: privacy.hidden,
          onCreate: () => _addMovement(context, MovementType.income),
          onEdit: (movement) => _editMovement(context, movement),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WeatherCard(),
              const SizedBox(height: 12),
              const AirQualityCard(),
              const SizedBox(height: 12),
              const GithubProfileCard(),
              const SizedBox(height: 12),
              FirebaseStatusCard(status: firebaseStatus),
            ],
          ),
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Hola, estudiante UNSAAC',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Este es el resumen de tus movimientos registrados.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              BlocSelector<MovementsBloc, MovementsState, WalletSummary>(
                selector: (state) => switch (state) {
                  MovementsReady(:final summary) => summary,
                  MovementsFailure(:final previousReady) =>
                    previousReady?.summary ?? summary,
                  _ => summary,
                },
                builder: (context, selected) => BalanceCard(
                  summary: selected,
                  hideBalance: privacy.hidden,
                  onTogglePrivacy: context.read<PrivacyCubit>().toggle,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: isSaving
                          ? null
                          : () => _addMovement(context, MovementType.income),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Ingreso'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () => _addMovement(context, MovementType.expense),
                      icon: const Icon(Icons.remove_rounded),
                      label: const Text('Egreso'),
                    ),
                  ),
                ],
              ),
              if (isSaving) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(
                  semanticsLabel: 'Guardando movimiento',
                ),
                const SizedBox(height: 4),
                const Text('Guardando…'),
              ],
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _MovementsList extends StatelessWidget {
  const _MovementsList({
    required this.hideAmounts,
    required this.onEdit,
    required this.header,
    required this.footer,
    required this.onCreate,
  });

  final Widget header;
  final Widget footer;
  final VoidCallback onCreate;

  final bool hideAmounts;
  final ValueChanged<Movement> onEdit;

  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<MovementsBloc, MovementsState, MovementsReady?>(
    selector: (state) => switch (state) {
      MovementsReady() => state,
      MovementsFailure(:final previousReady) => previousReady,
      _ => null,
    },
    builder: (context, ready) {
      if (ready == null) return const SizedBox.shrink();
      final theme = Theme.of(context);
      final visible = ready.visibleMovements;
      final controls = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Últimos movimientos',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                ready.filter == MovementFilter.all && ready.query.trim().isEmpty
                    ? '${ready.summary.movements.length} registros'
                    : '${visible.length} de ${ready.summary.movements.length} registros',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _MovementSearch(query: ready.query),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (filter, label) in const [
                (MovementFilter.all, 'Todos'),
                (MovementFilter.income, 'Ingresos'),
                (MovementFilter.expense, 'Egresos'),
              ])
                ChoiceChip(
                  label: Text(label),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  padding: EdgeInsets.zero,
                  showCheckmark: false,
                  selected: ready.filter == filter,
                  onSelected: (_) => context.read<MovementsBloc>().add(
                    MovementsFilterChanged(filter),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      );
      return ListView.builder(
        scrollCacheExtent: const ScrollCacheExtent.pixels(600),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: 3 + (visible.isEmpty ? 1 : visible.length),
        itemBuilder: (context, index) {
          if (index == 0) return header;
          if (index == 1) return controls;
          if (index == 2 + (visible.isEmpty ? 1 : visible.length)) {
            return footer;
          }
          if (visible.isEmpty) {
            return _EmptyMovements(
              filtered: !ready.summary.isEmpty,
              searching: ready.query.trim().isNotEmpty,
              onCreate: onCreate,
            );
          }
          final movement = visible[index - 2];
          return Padding(
            key: ValueKey(movement.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: MovementTile(
              movement: movement,
              hideAmount: hideAmounts,
              onTap: () => context.pushNamed(
                AppRoutes.movementName,
                pathParameters: {'id': movement.id},
              ),
              onEdit: ready.isSaving ? null : () => onEdit(movement),
              onDelete: ready.isSaving
                  ? null
                  : () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('¿Eliminar movimiento?'),
                          content: Text(
                            'Se moverá “${movement.title}” a la papelera.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancelar'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      );
                      if (context.mounted && confirmed == true) {
                        context.read<MovementsBloc>().add(
                          MovementRemoved(movement.id),
                        );
                      }
                    },
            ),
          );
        },
      );
    },
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements({
    this.filtered = false,
    this.searching = false,
    required this.onCreate,
  });
  final VoidCallback onCreate;

  final bool filtered;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              filtered
                  ? (searching
                        ? 'No se encontraron movimientos.'
                        : 'No hay movimientos de este tipo.')
                  : 'Todavía no registraste movimientos.',
            ),
            if (!filtered)
              TextButton(
                onPressed: onCreate,
                child: const Text('Crear movimiento'),
              ),
          ],
        ),
      ),
    );
  }
}

class _MovementSearch extends StatefulWidget {
  const _MovementSearch({required this.query});
  final String query;

  @override
  State<_MovementSearch> createState() => _MovementSearchState();
}

class _MovementSearchState extends State<_MovementSearch> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('movement-search'),
    controller: _controller,
    decoration: const InputDecoration(
      labelText: 'Buscar por título o categoría',
      prefixIcon: Icon(Icons.search),
    ),
    onChanged: (query) =>
        context.read<MovementsBloc>().add(MovementsSearchChanged(query)),
  );
}
