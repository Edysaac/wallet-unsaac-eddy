import 'package:equatable/equatable.dart';

/// Solo campos públicos necesarios para mostrar el perfil autenticado.
class GithubProfile extends Equatable {
  const GithubProfile({
    required this.login,
    required this.name,
    required this.publicRepos,
  });
  final String login;
  final String? name;
  final int publicRepos;
  @override
  List<Object?> get props => [login, name, publicRepos];
}
