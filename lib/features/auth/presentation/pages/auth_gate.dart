import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.firebaseStatus,
    this.showDemoHint = false,
  });
  final FirebaseStatus firebaseStatus;
  final bool showDemoHint;

  static String? _message(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        _message(current) != null && _message(current) != _message(previous),
    listener: (context, state) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_message(state)!)));
    },
    child: BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (_, current) => current is! AuthLoading,
      builder: (context, state) => switch (state) {
        AuthInitial() || AuthLoading() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        AuthAuthenticated(:final user) => WalletHomePage(
          firebaseStatus: firebaseStatus,
          userEmail: user.email,
        ),
        AuthUnauthenticated() => LoginPage(showDemoHint: showDemoHint),
      },
    ),
  );
}
