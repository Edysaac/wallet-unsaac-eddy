import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_form_field.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/password_reset_dialog.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.showDemoHint = false});
  final bool showDemoHint;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (context.read<AuthBloc>().state is AuthLoading) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      AuthLoginRequested(email: _email.text.trim(), password: _password.text),
    );
  }

  Future<void> _requestPasswordReset() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => PasswordResetDialog(initialEmail: _email.text.trim()),
    );
    if (!mounted || email == null) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(AuthPasswordResetRequested(email));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthState>(
    builder: (context, state) {
      final loading = state is AuthLoading;
      return AuthScaffold(
        title: 'Iniciar sesión',
        subtitle: 'Accede a tu billetera universitaria.',
        showDemoHint: widget.showDemoHint,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFormField(
                controller: _email,
                label: 'Correo electrónico',
                icon: Icons.email_outlined,
                validator: AuthValidators.email,
                enabled: !loading,
              ),
              const SizedBox(height: 16),
              AuthFormField(
                controller: _password,
                label: 'Contraseña',
                icon: Icons.lock_outline,
                validator: AuthValidators.password,
                isPassword: true,
                enabled: !loading,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: loading ? null : _requestPasswordReset,
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: loading ? null : _submit,
                child: loading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Ingresar'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: loading
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              RegisterPage(showDemoHint: widget.showDemoHint),
                        ),
                      ),
                child: const Text('Crear cuenta'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
