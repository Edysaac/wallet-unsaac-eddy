import 'package:equatable/equatable.dart';

sealed class GithubProfileEvent extends Equatable {
  const GithubProfileEvent();
  @override
  List<Object?> get props => const [];
}

final class GithubProfileRequested extends GithubProfileEvent {
  const GithubProfileRequested();
}
