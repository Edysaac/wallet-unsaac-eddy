import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'helpers/fake_auth_repository.dart';
import 'auth_widget_test.dart' show tapVisible;

void main() {
  late InMemoryWalletRepository repository;
  late FakeAuthRepository auth;
  setUp(() {
    repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [],
    );
    auth = FakeAuthRepository(user: testAuthUser);
  });
  tearDown(() async {
    await repository.dispose();
    await auth.dispose();
  });
  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        themePreferences: ThemePreferences(
          await SharedPreferences.getInstance(),
        ),
        authRepository: auth,
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Crear movimiento'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Future<void> create(WidgetTester tester) async {
    await tapVisible(tester, find.text('Crear movimiento'));
    await tester.enterText(field('Título'), 'Beca de estudios');
    await tester.enterText(field('Monto (S/)'), '125,50');
    await tester.enterText(field('Categoría'), 'Universidad');
    await tapVisible(tester, find.text('Guardar'));
  }

  testWidgets('estado vacío permite alta completa desde formulario', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    await create(tester);
    final saved = (await repository.loadSummary()).movements.single;
    expect(saved.title, 'Beca de estudios');
    expect(saved.category, 'Universidad');
    expect(saved.amount, 125.5);
    expect(find.text('Nuevo movimiento'), findsNothing);
  });
  testWidgets(
    'rechaza título vacío, cero, negativo e infinito sin cerrar la hoja',
    (tester) async {
      await open(tester);
      await tapVisible(tester, find.text('Crear movimiento'));
      await tapVisible(tester, find.text('Guardar'));
      expect(find.text('Ingresa un título.'), findsOneWidget);
      await tester.enterText(field('Título'), 'Prueba');
      for (final invalid in ['0', '-1', 'Infinity', '1.234']) {
        await tester.enterText(field('Monto (S/)'), invalid);
        await tapVisible(tester, find.text('Guardar'));
        expect(find.text('Nuevo movimiento'), findsOneWidget);
        expect((await repository.loadSummary()).isEmpty, isTrue);
      }
      await tapVisible(tester, find.text('Cancelar'));
      expect((await repository.loadSummary()).isEmpty, isTrue);
    },
  );
  testWidgets(
    'cancelar eliminación conserva datos; confirmar conserva ID en papelera',
    (tester) async {
      await open(tester);
      await create(tester);
      final id = (await repository.loadSummary()).movements.single.id;
      await tester.dragUntilVisible(
        find.byTooltip('Eliminar Beca de estudios'),
        find.byType(ListView).first,
        const Offset(0, 250),
      );
      await tapVisible(tester, find.byTooltip('Eliminar Beca de estudios'));
      await tapVisible(tester, find.text('Cancelar'));
      expect((await repository.loadSummary()).movements.single.id, id);
      await tapVisible(tester, find.byTooltip('Eliminar Beca de estudios'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Eliminar'));
      expect((await repository.loadSummary()).isEmpty, isTrue);
      final deleted = await tester.runAsync(() async {
        final trash = await repository.watchDeleted().first;
        await repository.dispose();
        return trash;
      });
      expect(deleted!.movements.single.id, id);
    },
  );
}
