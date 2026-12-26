import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'acceso de demostración → billetera → Panel con gráficas y filtro',
    (tester) async {
      final auth = InMemoryAuthRepository(latency: Duration.zero);
      final wallet = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          Movement(
            id: 's9-income',
            title: 'Beca de integración',
            category: 'Beca',
            amount: 300,
            type: MovementType.income,
            date: DateTime(2026, 12, 1),
          ),
          Movement(
            id: 's9-expense',
            title: 'Material de integración',
            category: 'Estudio',
            amount: 50,
            type: MovementType.expense,
            date: DateTime(2026, 12, 2),
          ),
        ],
      );
      try {
        // App, router, providers, Blocs y widgets reales en el emulador.
        // Solo las fuentes de datos son locales: no inicia Firebase ni usa tokens.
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
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(DashboardPage), findsNothing);
        await tester.enterText(
          find.byType(TextFormField).at(0),
          InMemoryAuthRepository.demoEmail,
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          InMemoryAuthRepository.demoPassword,
        );
        final login = find.widgetWithText(FilledButton, 'Ingresar');
        await tester.ensureVisible(login);
        await tester.tap(login);
        await tester.pumpAndSettle();
        expect(auth.currentUser?.uid, 'demo-student');
        expect(find.byType(WalletHomePage), findsOneWidget);
        expect(find.text('Beca de integración'), findsOneWidget);
        await tester.tap(find.widgetWithText(NavigationDestination, 'Panel'));
        await tester.pumpAndSettle();
        expect(find.byType(DashboardPage), findsOneWidget);
        expect(find.byKey(const ValueKey('dashboard_Saldo')), findsOneWidget);
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('dashboard_Saldo')))
              .data,
          'S/ 250.00',
        );
        final pie = find.byType(PieChart);
        final bars = find.byType(BarChart);
        expect(pie, findsOneWidget);
        expect(bars, findsOneWidget);
        await tester.ensureVisible(pie);
        await tester.pumpAndSettle();
        expect(tester.widget<PieChart>(pie).data.sections.map((s) => s.value), [
          300,
          50,
        ]);
        await tester.ensureVisible(bars);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<BarChart>(bars)
              .data
              .barGroups
              .single
              .barRods
              .map((r) => r.toY),
          [300, 50],
        );
        final filter = find.byKey(const ValueKey('dashboard_filter_expense'));
        await tester.ensureVisible(filter);
        await tester.pumpAndSettle();
        await tester.tap(filter);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('dashboard_Saldo')))
              .data,
          '-S/ 50.00',
        );
        expect(tester.widget<PieChart>(pie).data.sections.single.value, 50);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await auth.dispose();
        await wallet.dispose();
      }
    },
  );
}
