import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.initialName});
  final String? initialName;
  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final state = context.read<AuthBloc>().state;
    if (state is! AuthAuthenticated || state.isUpdatingProfile) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(AuthDisplayNameUpdateRequested(_name.text));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        current is AuthUnauthenticated ||
        (previous is AuthAuthenticated &&
            previous.isUpdatingProfile &&
            current is AuthAuthenticated &&
            !current.isUpdatingProfile &&
            current.message == AuthMessages.profileUpdated),
    listener: (context, _) => Navigator.pop(context),
    builder: (context, state) {
      final saving = state is AuthAuthenticated && state.isUpdatingProfile;
      return PopScope(
        canPop: !saving,
        child: AlertDialog(
          title: const Text('Editar perfil'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: TextFormField(
                controller: _name,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nombre para mostrar',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? AuthMessages.invalidDisplayName
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: saving ? null : _submit,
              child: saving
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar nombre'),
            ),
          ],
        ),
      );
    },
  );
}
