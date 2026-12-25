import 'package:bloc_test/bloc_test.dart';
import 'package:wallet_unsaac/features/github_profile/domain/failures/github_profile_failure.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_bloc.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_event.dart';
import 'package:wallet_unsaac/features/github_profile/presentation/blocs/github_profile/github_profile_state.dart';
import 'helpers/fake_github_profile_repository.dart';

void main() {
  blocTest<GithubProfileBloc, GithubProfileState>(
    'éxito autenticado controlado',
    build: () => GithubProfileBloc(repository: FakeGithubProfileRepository()),
    act: (bloc) => bloc.add(const GithubProfileRequested()),
    expect: () => [
      const GithubProfileLoading(),
      const GithubProfileReady(testGithubProfile),
    ],
  );
  for (final (reason, message) in [
    (
      GithubProfileFailureReason.unauthorized,
      GithubProfileMessages.unauthorized,
    ),
    (GithubProfileFailureReason.forbidden, GithubProfileMessages.forbidden),
  ]) {
    blocTest<GithubProfileBloc, GithubProfileState>(
      'error específico $reason',
      build: () => GithubProfileBloc(
        repository: FakeGithubProfileRepository()
          ..handler = () async => throw GithubProfileException(reason, message),
      ),
      act: (bloc) => bloc.add(const GithubProfileRequested()),
      expect: () => [
        const GithubProfileLoading(),
        GithubProfileFailure(message, reason),
      ],
    );
  }
}
