import 'helpers/movement_form_actions.dart';
import 'package:flutter/material.dart';
import 'helpers/fake_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';

Future<void> openApp(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    WalletApp(
      authRepository: FakeAuthRepository(user: testAuthUser),
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: ThemePreferences(await SharedPreferences.getInstance()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openClearDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Opciones del historial'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Vaciar historial'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ingreso, egreso y eliminación actualizan saldo y registros', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('Ingreso'));
    await completeMovementForm(tester);
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,424.60'), findsOneWidget);
    expect(find.text('8 registros'), findsOneWidget);
    await tester.tap(find.text('Egreso'));
    await completeMovementForm(tester, expense: true);
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,399.10'), findsOneWidget);
    expect(find.text('9 registros'), findsOneWidget);
    await Scrollable.ensureVisible(
      tester.element(find.byTooltip('Eliminar Sueldo de prácticas')),
      alignment: 1,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Eliminar Sueldo de prácticas'));
    await confirmMovementDelete(tester);
    await tester.pumpAndSettle();
    expect(find.text('Sueldo de prácticas'), findsNothing);
    expect(find.text('S/ 199.10'), findsOneWidget);
    expect(find.text('8 registros'), findsOneWidget);
  });

  testWidgets('vaciar requiere confirmar; cancelar conserva los datos', (
    tester,
  ) async {
    await openApp(tester);
    await openClearDialog(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('S/ 1,274.60'), findsOneWidget);
    expect(find.text('7 registros'), findsOneWidget);
    await openClearDialog(tester);
    await tester.tap(find.text('Vaciar'));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    expect(find.text('0 registros'), findsOneWidget);
    expect(find.text('S/ 0.00'), findsNWidgets(3));
  });

  testWidgets('las acciones caben en una pantalla de teléfono', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await openApp(tester);
    expect(find.byTooltip('Opciones del historial'), findsOneWidget);
  });
}
