import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

void main() {
  final original = Movement(
    id: 'stable-id',
    title: 'Beca',
    category: 'Estudios',
    amount: 150,
    type: MovementType.income,
    date: DateTime(2026, 12, 6),
    createdBy: 'owner',
    createdAt: DateTime(2026, 12, 1),
  );

  test(
    'eliminar y restaurar conserva ID, datos, auditoría y saldo sin duplicar',
    () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [original],
      );
      expect((await repository.softDelete(original.id)).balance, 0);
      expect(
        (await repository.watchDeleted().first).movements.single.deletedAt,
        isNotNull,
      );
      final restored = await repository.restoreMovement(original.id);
      expect(restored.movements.single, original);
      expect(restored.balance, 150);
      expect((await repository.watchDeleted().first).movements, isEmpty);
      expect((await repository.restoreMovement(original.id)).movements, [
        original,
      ]);
      await expectLater(
        repository.restoreMovement('missing'),
        throwsStateError,
      );
      await repository.dispose();
    },
  );

  testWidgets('restaurar reconstruye papelera; reabrir mantiene vacío', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [original.copyWith(deletedAt: DateTime(2026, 12, 6))],
    );
    var notifications = 0;
    Widget app() => MaterialApp(
      home: TrashPage(
        repository: repository,
        onRestored: () => notifications++,
      ),
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('ID: stable-id'), findsOneWidget);
    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();
    expect(find.text('La papelera está vacía.'), findsOneWidget);
    expect(notifications, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('La papelera está vacía.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    final active = await tester.runAsync(() async {
      final result = await repository.loadSummary();
      await repository.dispose();
      return result;
    });
    expect(active!.movements.single, original);
  });

  testWidgets(
    'fallo de restauración conserva el registro y permite reintentar',
    (tester) async {
      final repository = _FailRestore(
        movements: [original.copyWith(deletedAt: DateTime(2026, 12, 6))],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TrashPage(
            repository: repository,
            onRestored: () => fail('No debe confirmar un fallo'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restaurar'));
      await tester.pumpAndSettle();
      expect(
        find.text('No se pudo restaurar. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('ID: stable-id'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Restaurar'))
            .onPressed,
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(repository.dispose);
    },
  );
}

class _FailRestore extends InMemoryWalletRepository {
  _FailRestore({required super.movements}) : super(latency: Duration.zero);
  @override
  Future<Never> restoreMovement(String id) async =>
      throw StateError('sin conexión');
}
