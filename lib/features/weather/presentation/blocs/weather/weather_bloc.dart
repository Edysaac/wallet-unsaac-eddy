import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/failures/weather_failure.dart';
import '../../../domain/repositories/weather_repository.dart';
import 'weather_event.dart';
import 'weather_state.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required this.repository}) : super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }
  final WeatherRepository repository;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    if (state is WeatherLoading) return;
    emit(const WeatherLoading());
    try {
      final weather = await repository.fetchCurrentWeather();
      if (!emit.isDone) emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      if (!emit.isDone) emit(WeatherFailure(error.message, error.reason));
    } on Exception {
      if (!emit.isDone) {
        emit(
          const WeatherFailure(
            WeatherMessages.unknown,
            WeatherFailureReason.unknown,
          ),
        );
      }
    }
  }
}
