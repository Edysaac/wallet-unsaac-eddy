import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/edit_profile_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'auth_widget_test.dart' show openAuthApp, tapVisible;
import 'helpers/fake_auth_repository.dart';

const updatedUser = AuthUser(
  uid: 'student-1',
  email: 'student@unsaac.edu.pe',
  displayName: 'Eddy',
);

class _ProfileUserStub extends Fake implements User {
  String? name;
  FirebaseAuthException? failure;
  @override
  String get uid => testAuthUser.uid;
  @override
  String get email => testAuthUser.email;
  @override
  String? get displayName => name;
  @override
  Future<void> updateDisplayName(String? displayName) async {
    if (failure != null) throw failure!;
    name = displayName;
  }
}

class _ProfileAuthStub extends Fake implements FirebaseAuth {
  _ProfileAuthStub(this.user);
  final _ProfileUserStub? user;
  @override
  User? get currentUser => user;
}

void main() {
  test(
    'AuthUser y AuthAuthenticated comparan el nombre por valor sin alterar el original',
    () {
      final updated = testAuthUser.copyWith(displayName: 'Eddy');
      expect(updated, updatedUser);
      expect(updated.uid, testAuthUser.uid);
      expect(testAuthUser.displayName, isNull);
      expect(
        AuthAuthenticated(updated),
        isNot(const AuthAuthenticated(testAuthUser)),
      );
      expect(AuthAuthenticated(updated), const AuthAuthenticated(updatedUser));
      expect(
        const AuthAuthenticated(testAuthUser, isUpdatingProfile: true),
        isNot(const AuthAuthenticated(testAuthUser)),
      );
    },
  );

  group('Bloc de perfil', () {
    late FakeAuthRepository repository;
    setUp(() => repository = FakeAuthRepository(user: testAuthUser));
    tearDown(() => repository.dispose());

    blocTest<AuthBloc, AuthState>(
      'publica el nuevo nombre sin depender de eventos del SDK',
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (bloc) => bloc.add(const AuthDisplayNameUpdateRequested(' Eddy ')),
      expect: () => [
        const AuthAuthenticated(testAuthUser, isUpdatingProfile: true),
        const AuthAuthenticated(
          updatedUser,
          message: AuthMessages.profileUpdated,
        ),
      ],
      verify: (_) {
        expect(repository.profileName, 'Eddy');
        expect(repository.currentUser?.uid, testAuthUser.uid);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'rechaza nombre vacío sin modificar usuario ni llamar al repositorio',
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (bloc) => bloc.add(const AuthDisplayNameUpdateRequested('   ')),
      expect: () => [
        const AuthAuthenticated(
          testAuthUser,
          message: AuthMessages.invalidDisplayName,
        ),
      ],
      verify: (_) {
        expect(repository.profileCalls, 0);
        expect(repository.currentUser, testAuthUser);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'fallo conserva nombre y uid anteriores',
      build: () {
        repository.profileError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );
        return AuthBloc(repository: repository);
      },
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (bloc) => bloc.add(const AuthDisplayNameUpdateRequested('Eddy')),
      expect: () => [
        const AuthAuthenticated(testAuthUser, isUpdatingProfile: true),
        const AuthAuthenticated(testAuthUser, message: AuthMessages.network),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'error inesperado no expone detalles',
      build: () {
        repository.profileError = Exception('detalle privado');
        return AuthBloc(repository: repository);
      },
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (bloc) => bloc.add(const AuthDisplayNameUpdateRequested('Eddy')),
      expect: () => [
        const AuthAuthenticated(testAuthUser, isUpdatingProfile: true),
        const AuthAuthenticated(testAuthUser, message: AuthMessages.unknown),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'sin sesión ignora la edición de perfil',
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthUnauthenticated(),
      act: (bloc) => bloc.add(const AuthDisplayNameUpdateRequested('Eddy')),
      expect: () => <AuthState>[],
      verify: (_) => expect(repository.profileCalls, 0),
    );

    test(
      'el stream local y la respuesta conservan el mismo usuario actualizado',
      () async {
        repository.emitProfileChanges = true;
        final bloc = AuthBloc(repository: repository)..add(const AuthStarted());
        await bloc.stream.firstWhere((s) => s is AuthAuthenticated);
        final finished = bloc.stream.firstWhere(
          (s) =>
              s is AuthAuthenticated &&
              s.message == AuthMessages.profileUpdated,
        );
        bloc.add(const AuthDisplayNameUpdateRequested('Eddy'));
        expect(
          await finished,
          const AuthAuthenticated(
            updatedUser,
            message: AuthMessages.profileUpdated,
          ),
        );
        expect(repository.profileCalls, 1);
        await bloc.close();
      },
    );

    test(
      'durante el guardado bloquea otra edición y cierre de sesión',
      () async {
        repository.pendingProfile = Completer<void>();
        final bloc = AuthBloc(repository: repository)..add(const AuthStarted());
        await bloc.stream.firstWhere((s) => s is AuthAuthenticated);
        bloc.add(const AuthDisplayNameUpdateRequested('Eddy'));
        await bloc.stream.firstWhere(
          (s) => s is AuthAuthenticated && s.isUpdatingProfile,
        );
        bloc.add(const AuthDisplayNameUpdateRequested('Otro'));
        bloc.add(const AuthLogoutRequested());
        await Future<void>.delayed(Duration.zero);
        expect(repository.profileCalls, 1);
        expect(repository.logoutCalls, 0);
        final finished = bloc.stream.firstWhere(
          (s) => s is AuthAuthenticated && !s.isUpdatingProfile,
        );
        repository.pendingProfile!.complete();
        await finished;
        await bloc.close();
      },
    );
  });

  group('Repositorio local', () {
    late InMemoryAuthRepository repository;
    setUp(() => repository = InMemoryAuthRepository(latency: Duration.zero));
    tearDown(() => repository.dispose());

    test(
      'conserva nombre, uid y contraseña después de salir y volver a entrar',
      () async {
        final original = await repository.signIn(
          email: InMemoryAuthRepository.demoEmail,
          password: InMemoryAuthRepository.demoPassword,
        );
        final updated = await repository.updateDisplayName(' Eddy ');
        expect(updated.uid, original.uid);
        expect(updated.email, original.email);
        expect(updated.displayName, 'Eddy');
        await repository.signOut();
        expect(
          await repository.signIn(
            email: original.email,
            password: InMemoryAuthRepository.demoPassword,
          ),
          updated,
        );
      },
    );

    test('nombre vacío falla y conserva los datos anteriores', () async {
      final original = await repository.signIn(
        email: InMemoryAuthRepository.demoEmail,
        password: InMemoryAuthRepository.demoPassword,
      );
      await expectLater(
        repository.updateDisplayName('  '),
        throwsA(
          isA<AuthException>().having(
            (e) => e.reason,
            'reason',
            AuthFailureReason.invalidDisplayName,
          ),
        ),
      );
      expect(repository.currentUser, original);
    });

    test('sin sesión no crea una cuenta', () async {
      await expectLater(
        repository.updateDisplayName('Eddy'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.reason,
            'reason',
            AuthFailureReason.unauthenticated,
          ),
        ),
      );
      expect(repository.currentUser, isNull);
    });
  });

  group('Adaptador Firebase con SDK falso', () {
    test('actualiza el nombre y devuelve snapshot con mismo uid', () async {
      final user = _ProfileUserStub();
      final repo = FirebaseAuthRepository(auth: _ProfileAuthStub(user));
      expect(await repo.updateDisplayName(' Eddy '), updatedUser);
      expect(repo.currentUser, updatedUser);
      expect(user.name, 'Eddy');
    });

    test('rechaza vacío y ausencia de sesión', () async {
      final repo = FirebaseAuthRepository(auth: _ProfileAuthStub(null));
      await expectLater(
        repo.updateDisplayName('  '),
        throwsA(
          isA<AuthException>().having(
            (e) => e.reason,
            'reason',
            AuthFailureReason.invalidDisplayName,
          ),
        ),
      );
      await expectLater(
        repo.updateDisplayName('Eddy'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.reason,
            'reason',
            AuthFailureReason.unauthenticated,
          ),
        ),
      );
    });

    test('traduce fallo de Firebase y no modifica el usuario', () async {
      final user = _ProfileUserStub()
        ..failure = FirebaseAuthException(code: 'network-request-failed');
      final repo = FirebaseAuthRepository(auth: _ProfileAuthStub(user));
      await expectLater(
        repo.updateDisplayName('Eddy'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            AuthMessages.network,
          ),
        ),
      );
      expect(repo.currentUser, testAuthUser);
    });
  });

  group('Interfaz del perfil', () {
    late FakeAuthRepository repository;
    setUp(() => repository = FakeAuthRepository(user: testAuthUser));
    tearDown(() => repository.dispose());

    Future<void> openProfile(WidgetTester tester) async {
      await tapVisible(tester, find.byTooltip('Opciones del historial'));
      await tapVisible(tester, find.text('Editar perfil'));
    }

    Finder nameField() =>
        find.widgetWithText(TextFormField, 'Nombre para mostrar');

    testWidgets('muestra nombre e inicial y precarga al volver a editar', (
      tester,
    ) async {
      await openAuthApp(tester, repository);
      await openProfile(tester);
      await tester.enterText(nameField(), ' Eddy ');
      await tapVisible(tester, find.text('Guardar nombre'));
      expect(find.byType(EditProfileDialog), findsNothing);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Eddy')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(CircleAvatar),
          matching: find.text('E'),
        ),
        findsOneWidget,
      );
      expect(repository.currentUser?.uid, testAuthUser.uid);
      await openProfile(tester);
      expect(
        tester.widget<TextFormField>(nameField()).controller!.text,
        'Eddy',
      );
    });

    testWidgets('validación impide guardar un nombre de espacios', (
      tester,
    ) async {
      await openAuthApp(tester, repository);
      await openProfile(tester);
      await tester.enterText(nameField(), '   ');
      await tapVisible(tester, find.text('Guardar nombre'));
      expect(find.text(AuthMessages.invalidDisplayName), findsOneWidget);
      expect(repository.profileCalls, 0);
      expect(find.byType(EditProfileDialog), findsOneWidget);
    });

    testWidgets('cancelar conserva nombre e identidad', (tester) async {
      await openAuthApp(tester, repository);
      await openProfile(tester);
      await tester.enterText(nameField(), 'Otro nombre');
      await tapVisible(tester, find.text('Cancelar'));
      expect(repository.profileCalls, 0);
      expect(repository.currentUser, testAuthUser);
      expect(find.text('student@unsaac.edu.pe'), findsOneWidget);
    });

    testWidgets('error mantiene billetera y permite corregir y reintentar', (
      tester,
    ) async {
      repository.profileError = const AuthException(
        AuthFailureReason.network,
        AuthMessages.network,
      );
      await openAuthApp(tester, repository);
      await openProfile(tester);
      await tester.enterText(nameField(), 'Eddy');
      await tapVisible(tester, find.text('Guardar nombre'));
      expect(find.text(AuthMessages.network), findsOneWidget);
      expect(find.byType(EditProfileDialog), findsOneWidget);
      expect(find.byType(WalletHomePage), findsOneWidget);
      expect(repository.currentUser, testAuthUser);
      repository.profileError = null;
      await tapVisible(tester, find.text('Guardar nombre'));
      expect(find.byType(EditProfileDialog), findsNothing);
      expect(repository.currentUser, updatedUser);
    });

    testWidgets('guardado muestra progreso y deshabilita los botones', (
      tester,
    ) async {
      repository.pendingProfile = Completer<void>();
      await openAuthApp(tester, repository);
      await openProfile(tester);
      await tester.enterText(nameField(), 'Eddy');
      await tester.tap(find.text('Guardar nombre'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byType(EditProfileDialog),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(repository.profileCalls, 1);
      repository.pendingProfile!.complete();
      await tester.pumpAndSettle();
      expect(repository.currentUser, updatedUser);
    });
  });
}
