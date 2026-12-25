import '../domain/entities/github_profile.dart';
import '../domain/failures/github_profile_failure.dart';

abstract final class GithubProfileMapper {
  static GithubProfile fromJson(Map<String, dynamic> json) {
    final login = json['login'];
    final name = json['name'];
    final repos = json['public_repos'];
    if (login is! String ||
        login.trim().isEmpty ||
        (name != null && name is! String) ||
        repos is! int ||
        repos < 0) {
      throw const GithubProfileException(
        GithubProfileFailureReason.invalidResponse,
        GithubProfileMessages.invalidResponse,
      );
    }
    return GithubProfile(
      login: login,
      name: name as String?,
      publicRepos: repos,
    );
  }
}
