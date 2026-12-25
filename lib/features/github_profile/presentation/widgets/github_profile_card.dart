import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/github_profile/github_profile_bloc.dart';
import '../blocs/github_profile/github_profile_event.dart';
import '../blocs/github_profile/github_profile_state.dart';

class GithubProfileCard extends StatelessWidget {
  const GithubProfileCard({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: BlocBuilder<GithubProfileBloc, GithubProfileState>(
        builder: (context, state) {
          final bloc = context.read<GithubProfileBloc>();
          void request() => bloc.add(const GithubProfileRequested());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Servicio autenticado · GitHub',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text('Consulta de perfil de solo lectura.'),
              const SizedBox(height: 12),
              switch (state) {
                GithubProfileInitial() => TextButton(
                  onPressed: request,
                  child: const Text('Consultar perfil GitHub'),
                ),
                GithubProfileLoading() => const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Consultando GitHub',
                  ),
                ),
                GithubProfileReady(:final profile) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Autenticado como @${profile.login}'),
                    if (profile.name != null) Text(profile.name!),
                    Text('Repositorios públicos: ${profile.publicRepos}'),
                    TextButton(
                      onPressed: request,
                      child: const Text('Actualizar perfil GitHub'),
                    ),
                  ],
                ),
                GithubProfileFailure(:final message) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    TextButton(
                      onPressed: request,
                      child: const Text('Reintentar GitHub'),
                    ),
                  ],
                ),
              },
            ],
          );
        },
      ),
    ),
  );
}
