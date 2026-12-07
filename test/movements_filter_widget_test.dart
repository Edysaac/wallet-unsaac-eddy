import 'helpers/movement_form_actions.dart';
import 'package:flutter/material.dart';
import 'helpers/fake_auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

void main() {
  testWidgets(
    'búsqueda y tipo combinados conservan saldo y recuperan la lista',
    (tester) async {
      await _openApp(tester);
      final card = tester.widget<BalanceCard>(find.byType(BalanceCard));
      final initialTiles = tester
          .widgetList<MovementTile>(find.byType(MovementTile))
          .toList();
      final movement = initialTiles.first.movement;
      final search = find.byKey(const ValueKey('movement-search'));
      await tester.enterText(search, movement.title.toUpperCase());
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<MovementTile>(find.byType(MovementTile))
            .every(
              (tile) =>
                  tile.movement.title.toLowerCase().contains(
                    movement.title.toLowerCase(),
                  ) ||
                  tile.movement.category.toLowerCase().contains(
                    movement.title.toLowerCase(),
                  ),
            ),
        isTrue,
      );
      expect(find.byType(MovementTile), findsWidgets);
      await tester.tap(
        find.widgetWithText(
          ChoiceChip,
          movement.isIncome ? 'Egresos' : 'Ingresos',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No se encontraron movimientos.'), findsOneWidget);
      expect(find.byType(MovementTile), findsNothing);
      expect(tester.widget<BalanceCard>(find.byType(BalanceCard)), same(card));
      await tester.enterText(search, '');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Todos'));
      await tester.pumpAndSettle();
      expect(find.text('7 registros'), findsOneWidget);
      expect(find.byType(MovementTile), findsNWidgets(7));
    },
  );

  testWidgets('buscar en una billetera vacía conserva Crear movimiento', (
    tester,
  ) async {
    await _openApp(
      tester,
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [],
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('movement-search')),
      'sin resultados',
    );
    await tester.pumpAndSettle();
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    expect(find.text('Crear movimiento'), findsOneWidget);
  });

  testWidgets(
    'los tres filtros cambian solo la lista y conservan la instancia de BalanceCard',
    (tester) async {
      await _openApp(tester);
      final card = tester.widget<BalanceCard>(find.byType(BalanceCard));
      for (final (label, count, type) in <(String, int, MovementType?)>[
        ('Ingresos', 3, MovementType.income),
        ('Egresos', 4, MovementType.expense),
        ('Todos', 7, null),
      ]) {
        await tester.tap(find.widgetWithText(ChoiceChip, label));
        await tester.pumpAndSettle();
        final tiles = tester.widgetList<MovementTile>(
          find.byType(MovementTile),
        );
        expect(tiles, hasLength(count));
        if (type != null) {
          expect(tiles.every((tile) => tile.movement.type == type), isTrue);
        }
        expect(
          tester.widget<BalanceCard>(find.byType(BalanceCard)),
          same(card),
        );
        expect(find.text('S/ 1,274.60'), findsOneWidget);
        expect(find.text('S/ 1,770.00'), findsOneWidget);
        expect(find.text('S/ 495.40'), findsOneWidget);
        expect(
          find.text(type == null ? '7 registros' : '$count de 7 registros'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'agregar conserva Ingresos y el saldo incluye también los egresos ocultos',
    (tester) async {
      await _openApp(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Ingresos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Egreso'));
      await completeMovementForm(tester, expense: true);
      await tester.pumpAndSettle();
      expect(find.text('3 de 8 registros'), findsOneWidget);
      expect(find.text('S/ 1,249.10'), findsOneWidget);
      expect(find.text('Egreso de demostración'), findsNothing);
      await tester.tap(find.text('Ingreso'));
      await completeMovementForm(tester);
      await tester.pumpAndSettle();
      expect(find.text('4 de 9 registros'), findsOneWidget);
      expect(find.text('S/ 1,399.10'), findsOneWidget);
      expect(find.text('Ingreso de demostración'), findsOneWidget);
      final context = tester.element(find.byType(WalletHomePage));
      expect(
        (context.read<MovementsBloc>().state as MovementsReady).filter,
        MovementFilter.income,
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Ingresos'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'un filtro sin coincidencias muestra vacío sin perder el saldo total',
    (tester) async {
      await _openApp(
        tester,
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [
            Movement(
              id: 'a',
              title: 'Beca',
              category: 'Estudios',
              amount: 100,
              type: MovementType.income,
              date: DateTime(2026, 11, 1),
            ),
          ],
        ),
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Egresos'));
      await tester.pumpAndSettle();
      expect(find.text('No hay movimientos de este tipo.'), findsOneWidget);
      expect(find.text('0 de 1 registros'), findsOneWidget);
      expect(find.text('S/ 100.00'), findsNWidgets(2));
      expect(find.byType(MovementTile), findsNothing);
    },
  );
}

Future<void> _openApp(
  WidgetTester tester, {
  InMemoryWalletRepository? repository,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    WalletApp(
      authRepository: FakeAuthRepository(user: testAuthUser),
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: ThemePreferences(await SharedPreferences.getInstance()),
      repository:
          repository ?? InMemoryWalletRepository(latency: Duration.zero),
    ),
  );
  await tester.pumpAndSettle();
}
