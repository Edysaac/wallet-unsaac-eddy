import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_auth_repository.dart';
import 'dashboard_calculator_test.dart' show dashboardSummary;
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/expense_comparison_card.dart';

Future<MovementsBloc> openDashboard(
  WidgetTester tester,
  InMemoryWalletRepository repository, {
  DashboardFilter filter = const DashboardFilter(),
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final bloc = MovementsBloc(repository: repository)
    ..add(const MovementsStarted());
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PrivacyCubit()),
        BlocProvider.value(value: bloc),
      ],
      child: MaterialApp(home: DashboardPage(initialFilter: filter)),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  addTearDown(() async {
    final closing = bloc.close();
    await tester.pump();
    await closing;
    await tester.runAsync(repository.dispose);
  });
  return bloc;
}

void main() {
  testWidgets(
    'línea diaria muestra cierres, responde al tipo y respeta privacidad',
    (tester) async {
      await openDashboard(
        tester,
        InMemoryWalletRepository(
          latency: Duration.zero,
          movements: dashboardSummary.movements,
        ),
      );
      var chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(
        chart.data.lineBarsData.single.lineChartStepData.stepDirection,
        LineChartStepData.stepDirectionForward,
      );
      expect(chart.data.lineBarsData.single.spots.map((e) => e.y), [
        1200,
        1650,
        1450,
        1400,
        1100,
      ]);
      expect(chart.data.lineBarsData.single.spots.map((e) => e.x), [
        0,
        1,
        2,
        3,
        29,
      ]);
      await tester.tap(find.byKey(const ValueKey('dashboard_filter_expense')));
      await tester.pumpAndSettle();
      chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(chart.data.lineBarsData.single.spots.map((e) => e.y), [
        -200,
        -250,
        -550,
      ]);
      expect(chart.data.minY, lessThan(-550));
      await tester.tap(find.byTooltip('Ocultar montos del panel'));
      await tester.pumpAndSettle();
      expect(find.byType(LineChart), findsNothing);
    },
  );
  testWidgets('línea maneja vacío, un día y saldo cero sin ejes degenerados', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardBalanceChart(
            data: DashboardCalculator.build(const WalletSummary(movements: [])),
          ),
        ),
      ),
    );
    expect(
      find.text('No hay movimientos para calcular el saldo diario.'),
      findsOneWidget,
    );
    expect(find.byType(LineChart), findsNothing);
    final movements = [
      dashboardSummary.movements.first,
      dashboardSummary.movements.first.copyWith(type: MovementType.expense),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardBalanceChart(
            data: DashboardCalculator.build(
              WalletSummary(movements: movements),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.single.spots.single.y, 0);
    expect(chart.data.maxX, greaterThan(chart.data.minX));
    expect(chart.data.maxY, greaterThan(chart.data.minY));
    expect(tester.takeException(), isNull);
  });
  testWidgets('indicadores, gráficas y filtro de egresos son coherentes', (
    tester,
  ) async {
    await openDashboard(
      tester,
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: dashboardSummary.movements,
      ),
    );
    expect(
      find.text('5 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(find.text('S/ 1,650.00'), findsWidgets);
    expect(find.text('S/ 1,100.00'), findsOneWidget);
    expect(find.text('+20.0 % · Aumento'), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dashboard_filter_expense')));
    await tester.pumpAndSettle();
    expect(
      find.text('3 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(find.text('-S/ 550.00'), findsOneWidget);
    final pie = tester.widget<PieChart>(find.byType(PieChart));
    expect(pie.data.sections.map((e) => e.value), [500, 50]);
    final bar = tester.widget<BarChart>(find.byType(BarChart));
    expect(bar.data.barGroups.map((e) => e.barRods[0].toY), [0, 0]);
    await tester.tap(find.byKey(const ValueKey('dashboard_filter_all')));
    await tester.pumpAndSettle();
    expect(
      find.text('5 movimientos en el período seleccionado'),
      findsOneWidget,
    );
  });

  testWidgets('rango inclusivo y quitar fechas conservan el tipo', (
    tester,
  ) async {
    await openDashboard(
      tester,
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: dashboardSummary.movements,
      ),
      filter: DashboardFilter(
        type: MovementType.expense,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      ),
    );
    expect(
      find.text('2 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(
      find.text('Sin base porcentual: el mes anterior no tuvo egresos.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('dashboard_clear_range')));
    await tester.pumpAndSettle();
    expect(find.text('+20.0 % · Aumento'), findsOneWidget);
    expect(
      find.text('3 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const ValueKey('dashboard_filter_expense')),
          )
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('dashboard_date_range')));
    await tester.pumpAndSettle();
    expect(find.text('Filtrar movimientos por fechas'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '12/01/2026');
    await tester.enterText(find.byType(TextField).at(1), '12/01/2026');
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(
      find.text('1 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(find.text('-S/ 300.00'), findsOneWidget);
  });

  testWidgets('vacío no crea gráficas ni divide por cero', (tester) async {
    await openDashboard(
      tester,
      InMemoryWalletRepository(latency: Duration.zero, movements: []),
    );
    expect(
      find.text('0 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(find.text('No hay movimientos para estos filtros.'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    await tester.tap(find.byKey(const ValueKey('dashboard_filter_expense')));
    await tester.pumpAndSettle();
    expect(find.text('No hay movimientos para estos filtros.'), findsOneWidget);
  });

  testWidgets('error inicial ofrece reintento funcional', (tester) async {
    await openDashboard(tester, _FailOnce());
    expect(find.text('No se pudieron cargar los movimientos.'), findsOneWidget);
    await tester.tap(find.text('Reintentar panel'));
    await tester.pumpAndSettle();
    expect(find.byType(PieChart), findsOneWidget);
  });

  testWidgets('carga y datos son estados distinguibles', (tester) async {
    final repository = _Pending();
    await openDashboard(tester, repository, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repository.pending.complete(dashboardSummary);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(PieChart), findsOneWidget);
  });

  testWidgets('cambios del Bloc actualizan gráficas sin otra fuente', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: dashboardSummary.movements,
    );
    final bloc = await openDashboard(tester, repository);
    bloc.add(const MovementRemoved('5'));
    await tester.pumpAndSettle();
    expect(
      find.text('4 movimientos en el período seleccionado'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<DashboardMonthlyChart>(find.byType(DashboardMonthlyChart))
          .data
          .expenses,
      250,
    );
    // Buscar en Billetera no modifica los filtros ni recalcula el agregado del Panel.
    final cached = tester
        .widget<DashboardCategoryChart>(find.byType(DashboardCategoryChart))
        .data;
    bloc.add(const MovementsSearchChanged('sin coincidencias'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DashboardCategoryChart>(find.byType(DashboardCategoryChart))
          .data,
      same(cached),
    );
    await tester.tap(find.byKey(const ValueKey('dashboard_filter_all')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DashboardCategoryChart>(find.byType(DashboardCategoryChart))
          .data,
      same(cached),
    );
  });

  testWidgets('privacidad oculta importes y gráficas, no destruye datos', (
    tester,
  ) async {
    await openDashboard(
      tester,
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: dashboardSummary.movements,
      ),
    );
    final cached = tester
        .widget<DashboardCategoryChart>(find.byType(DashboardCategoryChart))
        .data;
    await tester.tap(find.byTooltip('Ocultar montos del panel'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,100.00'), findsNothing);
    expect(find.byType(ExpenseComparisonCard), findsNothing);
    expect(find.byType(PieChart), findsNothing);
    expect(
      find.text('Montos y gráficas ocultos por privacidad.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Mostrar montos del panel'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DashboardCategoryChart>(find.byType(DashboardCategoryChart))
          .data,
      same(cached),
    );
  });

  testWidgets(
    'Panel comparte Bloc, conserva filtros entre cuatro pestañas y exige sesión',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final auth = FakeAuthRepository(user: testAuthUser);
      final wallet = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: dashboardSummary.movements,
      );
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          themePreferences: ThemePreferences(
            await SharedPreferences.getInstance(),
          ),
          authRepository: auth,
          repository: wallet,
        ),
      );
      await tester.pumpAndSettle();
      final bloc = tester
          .element(find.byType(WalletHomePage))
          .read<MovementsBloc>();
      final router = GoRouter.of(tester.element(find.byType(WalletHomePage)));
      await tester.tap(find.widgetWithText(NavigationDestination, 'Panel'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
      expect(
        tester.element(find.byType(DashboardPage)).read<MovementsBloc>(),
        same(bloc),
      );
      final panelElement = tester.element(find.byType(DashboardPage));
      await tester.tap(find.byKey(const ValueKey('dashboard_filter_expense')));
      await tester.pumpAndSettle();
      for (final name in ['Perfil', 'Ajustes', 'Billetera', 'Panel']) {
        await tester.tap(find.widgetWithText(NavigationDestination, name));
        await tester.pumpAndSettle();
      }
      expect(tester.element(find.byType(DashboardPage)), same(panelElement));
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey('dashboard_filter_expense')),
            )
            .selected,
        isTrue,
      );
      expect((bloc.state as MovementsReady).filter, MovementFilter.all);
      auth.changeUser(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      router.go('/dashboard');
      await tester.pumpAndSettle();
      expect(find.byType(DashboardPage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await wallet.dispose();
        await auth.dispose();
      });
    },
  );
}

class _FailOnce extends InMemoryWalletRepository {
  _FailOnce()
    : super(latency: Duration.zero, movements: dashboardSummary.movements);
  bool failed = false;
  @override
  Future<WalletSummary> loadSummary() async {
    if (!failed) {
      failed = true;
      throw Exception('Error controlado');
    }
    return super.loadSummary();
  }
}

class _Pending extends InMemoryWalletRepository {
  _Pending() : super(latency: Duration.zero);
  final pending = Completer<WalletSummary>();
  @override
  Future<WalletSummary> loadSummary() => pending.future;
}
