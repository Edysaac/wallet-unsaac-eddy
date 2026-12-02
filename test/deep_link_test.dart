import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/splash_page.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'auth_widget_test.dart' show openAuthApp;
import 'helpers/fake_auth_repository.dart';

const link = 'wallet://unsaac/movement/tx-001';

class _DelayedAuthRepository extends FakeAuthRepository {
  final initialUser = Completer<AuthUser?>();
  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield await initialUser.future;
    yield* changes.stream;
  }
}

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  void initialLink(WidgetTester tester) {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = link;
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
  }

  testWidgets('enlace recibido con sesión abre el detalle por URL', (
    tester,
  ) async {
    repository.user = testAuthUser;
    await openAuthApp(tester, repository);
    GoRouter.of(tester.element(find.byType(WalletHomePage))).go(link);
    await tester.pumpAndSettle();
    expect(find.byType(MovementDetailPage), findsOneWidget);
    expect(find.text('tx-001'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('enlace recibido sin sesión exige login sin mostrar el detalle', (
    tester,
  ) async {
    await openAuthApp(tester, repository);
    final router = GoRouter.of(tester.element(find.byType(LoginPage)));
    router.go(link);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MovementDetailPage), findsNothing);
  });

  testWidgets('arranque frío con sesión conserva el destino externo', (
    tester,
  ) async {
    initialLink(tester);
    repository.user = testAuthUser;
    await openAuthApp(tester, repository);
    expect(find.byType(MovementDetailPage), findsOneWidget);
    expect(find.text('tx-001'), findsOneWidget);
  });

  testWidgets('arranque frío sin sesión descarta el destino y exige login', (
    tester,
  ) async {
    initialLink(tester);
    await openAuthApp(tester, repository);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MovementDetailPage), findsNothing);
    repository.changeUser(testAuthUser);
    await tester.pumpAndSettle();
    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(find.byType(MovementDetailPage), findsNothing);
  });

  testWidgets('restauración lenta espera sin construir el detalle privado', (
    tester,
  ) async {
    initialLink(tester);
    final delayed = _DelayedAuthRepository();
    addTearDown(delayed.dispose);
    // openAuthApp espera pumpAndSettle; iniciar sin bloquear el stream.
    final opening = openAuthApp(tester, delayed);
    // Resolver desde un frame tras observar splash, antes de pumpAndSettle.
    tester.binding.addPostFrameCallback((_) {
      expect(find.byType(MovementDetailPage), findsNothing);
      expect(find.byType(SplashPage), findsOneWidget);
      delayed.initialUser.complete(testAuthUser);
    });
    await opening;
    expect(find.byType(MovementDetailPage), findsOneWidget);
  });
}
