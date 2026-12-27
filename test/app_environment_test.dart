import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/app_environment.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sin flavor conserva la base prod de pruebas host', () {
    expect(EnvironmentConfig.resolve(), AppEnvironment.prod);
  });
  test('dev coherente usa datos locales', () {
    final selected = EnvironmentConfig.resolve(flavor: 'dev', declared: 'dev');
    expect(selected, AppEnvironment.dev);
    expect(selected.usesFirebase, isFalse);
  });
  test('prod coherente habilita Firebase', () {
    expect(
      EnvironmentConfig.resolve(flavor: 'prod', declared: 'prod').usesFirebase,
      isTrue,
    );
  });
  test('APP_ENV selecciona dev cuando no hay plataforma con flavor', () {
    expect(EnvironmentConfig.resolve(declared: 'dev'), AppEnvironment.dev);
  });
  test('rechaza configuraciones cruzadas antes de acceder a los datos', () {
    for (final pair in [('dev', 'prod'), ('prod', 'dev')]) {
      expect(
        () => EnvironmentConfig.resolve(flavor: pair.$1, declared: pair.$2),
        throwsStateError,
      );
    }
  });
  test('rechaza nombres desconocidos en lugar de caer en prod', () {
    expect(
      () => EnvironmentConfig.resolve(flavor: 'staging'),
      throwsStateError,
    );
    expect(() => EnvironmentConfig.resolve(declared: 'typo'), throwsStateError);
  });
  test('bootstrap dev no inicializa ninguna app Firebase', () async {
    expect(Firebase.apps, isEmpty);
    final status = await FirebaseBootstrap.initialize(
      environment: AppEnvironment.dev,
    );
    expect(status.state, FirebaseState.notConfigured);
    expect(status.hint, contains('solo en memoria'));
    expect(Firebase.apps, isEmpty);
  });
  testWidgets(
    'dev no selecciona repositorios Firebase aunque el estado sea ready',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        WalletApp(
          environment: AppEnvironment.dev,
          firebaseStatus: const FirebaseStatus.ready(),
          themePreferences: ThemePreferences(
            await SharedPreferences.getInstance(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(LoginPage));
      expect(context.read<AuthRepository>(), isA<InMemoryAuthRepository>());
      expect(context.read<WalletRepository>(), isA<InMemoryWalletRepository>());
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
        'Wallet UNSAAC DEV',
      );
      expect(find.byType(Banner), findsOneWidget);
      expect(Firebase.apps, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
