import 'package:equatable/equatable.dart';
import '../../../domain/entities/github_profile.dart';
import '../../../domain/failures/github_profile_failure.dart';

sealed class GithubProfileState extends Equatable {
  const GithubProfileState();
  @override
  List<Object?> get props => const [];
}

final class GithubProfileInitial extends GithubProfileState {
  const GithubProfileInitial();
}

final class GithubProfileLoading extends GithubProfileState {
  const GithubProfileLoading();
}

final class GithubProfileReady extends GithubProfileState {
  const GithubProfileReady(this.profile);
  final GithubProfile profile;
  @override
  List<Object?> get props => [profile];
}

final class GithubProfileFailure extends GithubProfileState {
  const GithubProfileFailure(this.message, this.reason);
  final String message;
  final GithubProfileFailureReason reason;
  @override
  List<Object?> get props => [message, reason];
}
