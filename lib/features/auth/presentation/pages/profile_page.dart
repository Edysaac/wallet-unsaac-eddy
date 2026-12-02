import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../widgets/edit_profile_dialog.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthState>(
    builder: (context, state) {
      final user = state is AuthAuthenticated ? state.user : null;
      return Scaffold(
        appBar: AppBar(title: const Text('Mi perfil')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.account_circle_outlined, size: 72),
            Text(
              user?.displayName ?? 'Estudiante',
              textAlign: TextAlign.center,
            ),
            ListTile(
              title: const Text('Correo'),
              subtitle: Text(user?.email ?? ''),
            ),
            ListTile(title: const Text('UID'), subtitle: Text(user?.uid ?? '')),
            OutlinedButton.icon(
              onPressed: user == null
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) =>
                          EditProfileDialog(initialName: user.displayName),
                    ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar perfil'),
            ),
            FilledButton.icon(
              onPressed: user == null
                  ? null
                  : () => context.read<AuthBloc>().add(
                      const AuthLogoutRequested(),
                    ),
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      );
    },
  );
}
