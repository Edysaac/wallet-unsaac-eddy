import '../entities/github_profile.dart';

abstract interface class GithubProfileRepository {
  Future<GithubProfile> fetchProfile();
}
