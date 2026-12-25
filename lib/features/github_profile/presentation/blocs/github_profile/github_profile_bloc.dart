import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/failures/github_profile_failure.dart';
import '../../../domain/repositories/github_profile_repository.dart';
import 'github_profile_event.dart';
import 'github_profile_state.dart';

class GithubProfileBloc extends Bloc<GithubProfileEvent, GithubProfileState> {
  GithubProfileBloc({required this.repository})
    : super(const GithubProfileInitial()) {
    on<GithubProfileRequested>((event, emit) async {
      if (state is GithubProfileLoading) return;
      emit(const GithubProfileLoading());
      try {
        final profile = await repository.fetchProfile();
        if (!emit.isDone) emit(GithubProfileReady(profile));
      } on GithubProfileException catch (error) {
        if (!emit.isDone) {
          emit(GithubProfileFailure(error.message, error.reason));
        }
      } on Exception {
        if (!emit.isDone) {
          emit(
            const GithubProfileFailure(
              GithubProfileMessages.unknown,
              GithubProfileFailureReason.unknown,
            ),
          );
        }
      }
    });
  }
  final GithubProfileRepository repository;
}
