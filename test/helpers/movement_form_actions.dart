import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> completeMovementForm(
  WidgetTester tester, {
  bool expense = false,
}) async {
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Título'),
    expense ? 'Egreso de demostración' : 'Ingreso de demostración',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Monto (S/)'),
    expense ? '25.50' : '150',
  );
  await tester.ensureVisible(find.text('Guardar'));
  await tester.tap(find.text('Guardar'));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> confirmMovementDelete(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
  await tester.pump(const Duration(milliseconds: 500));
}
