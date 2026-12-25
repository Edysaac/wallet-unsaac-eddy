import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/dashboard_csv_export.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'dashboard_calculator_test.dart' show dashboardSummary;

void main() {
  test('CSV exacto con cabecera, orden del panel, decimales y CRLF', () {
    expect(
      DashboardCsv.encode(DashboardCalculator.build(dashboardSummary)),
      'categoria,total\r\n"Trabajo",1200.00\r\n"Educación",500.00\r\n"Beca",450.00\r\n"Transporte",50.00\r\n',
    );
    final filtered = DashboardCalculator.build(
      dashboardSummary,
      filter: DashboardFilter(
        type: MovementType.expense,
        from: DateTime(2026, 12, 1),
      ),
    );
    expect(
      DashboardCsv.encode(filtered),
      'categoria,total\r\n"Educación",300.00\r\n',
    );
    expect(
      DashboardCsv.encode(
        DashboardCalculator.build(const WalletSummary(movements: [])),
      ),
      'categoria,total\r\n',
    );
  });
  test(
    'escapa comas, comillas, saltos, Unicode y fórmulas sin alterar el agregado',
    () {
      final data = DashboardData(
        income: 10,
        expenses: 0,
        balance: 10,
        byMonth: [],
        movementCount: 2,
        byCategory: const [
          CategoryTotal(
            category: 'Educación, "útil"\nextra',
            total: 1.25,
            count: 1,
          ),
          CategoryTotal(category: '=1+1', total: 8.75, count: 1),
        ],
      );
      expect(
        DashboardCsv.encode(data),
        'categoria,total\r\n"Educación, ""útil""\nextra",1.25\r\n"\'=1+1",8.75\r\n',
      );
      expect(data.byCategory.last.category, '=1+1');
    },
  );
  testWidgets(
    'copia CSV filtrado, deshabilita privacidad/vacío y recupera un fallo',
    (tester) async {
      String? copied;
      var fail = false;
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            calls.add(call);
            if (fail) throw PlatformException(code: 'unavailable');
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final data = DashboardCalculator.build(
        dashboardSummary,
        filter: const DashboardFilter(type: MovementType.expense),
      );
      Future<void> show(DashboardData value, {bool hidden = false}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DashboardCsvExport(data: value, hidden: hidden),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(data);
      await tester.tap(find.byKey(const ValueKey('dashboard_export_csv')));
      await tester.pumpAndSettle();
      expect(
        copied,
        'categoria,total\r\n"Educación",500.00\r\n"Transporte",50.00\r\n',
      );
      expect(
        find.text(
          'CSV copiado. Puedes pegarlo en un documento u hoja de cálculo.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await show(data, hidden: true);
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      await show(DashboardCalculator.build(const WalletSummary(movements: [])));
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      expect(calls, hasLength(1));
      await show(data);
      fail = true;
      await tester.tap(find.byKey(const ValueKey('dashboard_export_csv')));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(
        find.text('No se pudo copiar el CSV. Inténtalo nuevamente.'),
        findsOneWidget,
      );
      fail = false;
      await tester.tap(find.byKey(const ValueKey('dashboard_export_csv')));
      await tester.pumpAndSettle();
      expect(calls, hasLength(3));
    },
  );
}
