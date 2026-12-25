import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import '../../domain/entities/dashboard_data.dart';
import '../widgets/dashboard_charts.dart';
import '../../domain/entities/expense_comparison.dart';
import '../widgets/expense_comparison_card.dart';
import '../widgets/dashboard_csv_export.dart';

typedef _PanelSource = ({WalletSummary? summary, bool loading, String? error});

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.initialFilter = const DashboardFilter(),
  });
  final DashboardFilter initialFilter;
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late DashboardFilter _filter = widget.initialFilter;
  WalletSummary? _cachedSummary;
  DashboardFilter? _cachedFilter;
  DashboardData? _cachedData;
  ExpenseComparison? _comparison;

  DashboardData _data(WalletSummary summary) {
    if (_cachedData == null ||
        _cachedSummary != summary ||
        _cachedFilter != _filter) {
      _cachedData = DashboardCalculator.build(summary, filter: _filter);
      _comparison = ExpenseComparison.calculate(summary, month: _filter.to);
      _cachedSummary = summary;
      _cachedFilter = _filter;
    }
    return _cachedData!;
  }

  String get _rangeLabel {
    final from = _filter.from;
    final to = _filter.to;
    if (from == null && to == null) return 'Todas las fechas';
    if (from == null) return 'Hasta ${formatShortDate(to!)}';
    if (to == null) return 'Desde ${formatShortDate(from)}';
    return '${formatShortDate(from)} – ${formatShortDate(to)}';
  }

  void _retry() => context.read<MovementsBloc>().add(const MovementsStarted());

  Future<void> _selectDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      initialDateRange: _filter.from != null && _filter.to != null
          ? DateTimeRange(start: _filter.from!, end: _filter.to!)
          : null,
      helpText: 'Filtrar movimientos por fechas',
      saveText: 'Aplicar',
      confirmText: 'Aplicar',
      cancelText: 'Cancelar',
    );
    if (!mounted || range == null) return;
    setState(
      () => _filter = _filter.copyWith(from: range.start, to: range.end),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hidden = context.select((PrivacyCubit cubit) => cubit.state.hidden);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel'),
        actions: [
          IconButton(
            tooltip: hidden
                ? 'Mostrar montos del panel'
                : 'Ocultar montos del panel',
            icon: Icon(
              hidden
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: context.read<PrivacyCubit>().toggle,
          ),
        ],
      ),
      body: BlocSelector<MovementsBloc, MovementsState, _PanelSource>(
        selector: (state) => switch (state) {
          MovementsInitial() ||
          MovementsLoading() => (summary: null, loading: true, error: null),
          MovementsReady(:final summary) => (
            summary: summary,
            loading: false,
            error: null,
          ),
          MovementsFailure(:final message, :final previousReady) => (
            summary: previousReady?.summary,
            loading: false,
            error: message,
          ),
        },
        builder: (context, source) {
          if (source.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (source.summary == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(source.error ?? 'No se pudo cargar el panel.'),
                    TextButton(
                      onPressed: _retry,
                      child: const Text('Reintentar panel'),
                    ),
                  ],
                ),
              ),
            );
          }
          final data = _data(source.summary!);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Resumen de movimientos',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Consulta tus ingresos y egresos por tipo y período.',
                ),
                if (source.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${source.error}\nSe conserva el último resumen disponible.',
                  ),
                  TextButton(
                    onPressed: _retry,
                    child: const Text('Reintentar panel'),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (type, label, key)
                        in const <(MovementType?, String, String)>[
                          (null, 'Todos', 'all'),
                          (MovementType.income, 'Ingresos', 'income'),
                          (MovementType.expense, 'Egresos', 'expense'),
                        ])
                      ChoiceChip(
                        key: ValueKey('dashboard_filter_$key'),
                        label: Text(label),
                        selected: _filter.type == type,
                        onSelected: (_) => setState(
                          () => _filter = _filter.copyWith(
                            type: type,
                            clearType: type == null,
                          ),
                        ),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('dashboard_date_range'),
                      onPressed: _selectDates,
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(_rangeLabel),
                    ),
                    if (_filter.from != null || _filter.to != null)
                      TextButton(
                        key: const ValueKey('dashboard_clear_range'),
                        onPressed: () => setState(
                          () => _filter = _filter.copyWith(clearRange: true),
                        ),
                        child: const Text('Quitar fechas'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth >= 600
                        ? (constraints.maxWidth - 24) / 3
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final (label, amount) in [
                          ('Ingresos', data.income),
                          ('Egresos', data.expenses),
                          ('Saldo', data.balance),
                        ])
                          SizedBox(
                            width: width,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(label),
                                    const SizedBox(height: 6),
                                    Text(
                                      hidden
                                          ? '••••••'
                                          : MoneyFormat.soles(amount),
                                      key: ValueKey('dashboard_$label'),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  '${data.movementCount} movimientos en el período seleccionado',
                ),
                const SizedBox(height: 20),
                DashboardCsvExport(data: data, hidden: hidden),
                if (!hidden) ...[
                  ExpenseComparisonCard(
                    comparison: _comparison!,
                    hasMovements: source.summary!.movements.any(
                      (m) => m.deletedAt == null,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (hidden)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Montos y gráficas ocultos por privacidad.'),
                    ),
                  )
                else if (data.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No hay movimientos para estos filtros.'),
                    ),
                  )
                else ...[
                  DashboardCategoryChart(data: data),
                  const SizedBox(height: 16),
                  DashboardMonthlyChart(data: data),
                  const SizedBox(height: 16),
                  DashboardBalanceChart(data: data),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
