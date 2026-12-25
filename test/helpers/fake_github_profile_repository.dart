import 'package:wallet_unsaac/features/github_profile/domain/entities/github_profile.dart';
import 'package:wallet_unsaac/features/github_profile/domain/repositories/github_profile_repository.dart';

const testGithubProfile = GithubProfile(
  login: 'usuario-prueba',
  name: 'Perfil de prueba',
  publicRepos: 2,
);

class FakeGithubProfileRepository implements GithubProfileRepository {
  int calls = 0;
  Future<GithubProfile> Function()? handler;
  @override
  Future<GithubProfile> fetchProfile() async {
    calls++;
    return handler == null ? testGithubProfile : await handler!();
  }
}
