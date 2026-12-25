import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/failures/air_quality_failure.dart';
import '../../../domain/repositories/air_quality_repository.dart';
import 'air_quality_event.dart';
import 'air_quality_state.dart';

class AirQualityBloc extends Bloc<AirQualityEvent, AirQualityState> {
  AirQualityBloc({required this.repository})
    : super(const AirQualityInitial()) {
    on<AirQualityRequested>(_onRequested);
    on<AirQualityRetryRequested>(_onRequested);
  }
  final AirQualityRepository repository;

  Future<void> _onRequested(
    AirQualityEvent event,
    Emitter<AirQualityState> emit,
  ) async {
    if (state is AirQualityLoading) return;
    emit(const AirQualityLoading());
    try {
      final quality = await repository.fetchCurrentAirQuality();
      if (!emit.isDone) emit(AirQualityReady(quality));
    } on AirQualityException catch (error) {
      if (!emit.isDone) emit(AirQualityFailure(error.message, error.reason));
    } on Exception {
      if (!emit.isDone) {
        emit(
          const AirQualityFailure(
            AirQualityMessages.unknown,
            AirQualityFailureReason.unknown,
          ),
        );
      }
    }
  }
}
