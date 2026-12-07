import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'movements_widget_test.dart' show openApp;

void main() {
  testWidgets(
    'editar desde el tile conserva id, posición y registros y actualiza el saldo',
    (tester) async {
      await openApp(tester);
      final context = tester.element(find.byType(WalletHomePage));
      final bloc = context.read<MovementsBloc>();
      final before = (bloc.state as MovementsReady).summary;
      await Scrollable.ensureVisible(
        tester.element(find.byTooltip('Editar Sueldo de prácticas')),
        alignment: 1,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Editar Sueldo de prácticas'));
      await tester.pumpAndSettle();
      expect(find.text('Editar movimiento'), findsOneWidget);
      final fields = find.byType(TextFormField);
      expect(
        tester.widget<TextFormField>(fields.at(0)).controller!.text,
        'Sueldo de prácticas',
      );
      expect(
        tester.widget<TextFormField>(fields.at(1)).controller!.text,
        '1200.00',
      );
      await tester.enterText(fields.at(0), 'Sueldo corregido');
      await tester.enterText(fields.at(1), '1300,50');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar movimiento'), findsNothing);
      expect(find.text('Sueldo corregido'), findsOneWidget);
      expect(find.text('S/ 1,375.10'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
      final after = (bloc.state as MovementsReady).summary;
      expect(
        after.movements.first,
        before.movements.first.copyWith(
          title: 'Sueldo corregido',
          amount: 1300.50,
        ),
      );
      expect(after.movements.skip(1), before.movements.skip(1));
    },
  );

  testWidgets('cancelar la edición no cambia el movimiento ni el saldo', (
    tester,
  ) async {
    await openApp(tester);
    await Scrollable.ensureVisible(
      tester.element(find.byTooltip('Editar Sueldo de prácticas')),
      alignment: 1,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar Sueldo de prácticas'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Cambio descartado',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '5');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Cambio descartado'), findsNothing);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(find.text('7 registros'), findsOneWidget);
  });

  testWidgets('el formulario impide título vacío y montos inválidos', (
    tester,
  ) async {
    await openApp(tester);
    await Scrollable.ensureVisible(
      tester.element(find.byTooltip('Editar Sueldo de prácticas')),
      alignment: 1,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar Sueldo de prácticas'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '   ');
    await tester.enterText(fields.at(1), '-5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa un título.'), findsOneWidget);
    expect(
      find.text('Ingresa un monto mayor que cero con hasta 2 decimales.'),
      findsOneWidget,
    );
    await tester.enterText(fields.first, 'Sueldo');
    for (final amount in ['', '0', 'NaN', 'Infinity', '10.999', '1e3']) {
      await tester.enterText(fields.at(1), amount);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar movimiento'), findsOneWidget);
      expect(
        find.text('Ingresa un monto mayor que cero con hasta 2 decimales.'),
        findsOneWidget,
      );
    }
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsOneWidget);
  });
}
