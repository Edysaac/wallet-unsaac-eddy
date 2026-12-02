import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';

enum SettingsSection {
  appearance('appearance', 'Apariencia', Icons.palette_outlined),
  privacy('privacy', 'Privacidad', Icons.visibility_off_outlined);

  const SettingsSection(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;

  static SettingsSection? parse(String value) =>
      values.where((section) => section.path == value).firstOrNull;
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ajustes')),
    body: ListView(
      children: [
        for (final section in SettingsSection.values)
          ListTile(
            leading: Icon(section.icon),
            title: Text(section.label),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.goNamed(
              AppRoutes.settingsSectionName,
              pathParameters: {'section': section.path},
            ),
          ),
      ],
    ),
  );
}

class SettingsSectionPage extends StatelessWidget {
  const SettingsSectionPage({super.key, required this.section});
  final String section;

  @override
  Widget build(BuildContext context) {
    final selected = SettingsSection.parse(section);
    return Scaffold(
      appBar: AppBar(
        title: Text(selected?.label ?? 'Sección no válida'),
        leading: BackButton(
          onPressed: () => context.goNamed(AppRoutes.settingsName),
        ),
      ),
      body: selected == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('La sección de ajustes no existe.'),
                  FilledButton(
                    onPressed: () => context.goNamed(AppRoutes.settingsName),
                    child: const Text('Volver a ajustes'),
                  ),
                ],
              ),
            )
          : switch (selected) {
              SettingsSection.appearance => BlocBuilder<ThemeCubit, ThemeState>(
                builder: (context, state) => ListView(
                  children: [
                    const ListTile(title: Text('Tema de la aplicación')),
                    for (final (mode, label) in const [
                      (ThemeMode.light, 'Claro'),
                      (ThemeMode.dark, 'Oscuro'),
                      (ThemeMode.system, 'Sistema'),
                    ])
                      ListTile(
                        title: Text(label),
                        selected: state.mode == mode,
                        trailing: state.mode == mode
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () => context.read<ThemeCubit>().setMode(mode),
                      ),
                  ],
                ),
              ),
              SettingsSection.privacy =>
                BlocBuilder<PrivacyCubit, PrivacyState>(
                  builder: (context, state) => SwitchListTile(
                    title: const Text('Ocultar montos'),
                    subtitle: const Text(
                      'Se aplica a la billetera y al detalle.',
                    ),
                    value: state.hidden,
                    onChanged: (_) => context.read<PrivacyCubit>().toggle(),
                  ),
                ),
            },
    );
  }
}
