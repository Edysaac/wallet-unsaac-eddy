import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/weather.dart';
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
  // Solo datos de dominio válidos; nunca cabeceras, JSON crudo ni API keys.
  // Su vida útil es la de este Bloc: no persiste al cerrar la aplicación.
  Weather? _lastValidWeather;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    if (state is WeatherLoading) return;
    emit(const WeatherLoading());
    try {
      final weather = await repository.fetchCurrentWeather();
      if (emit.isDone) return;
      _lastValidWeather = weather;
      emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      if (emit.isDone) return;
      final cached = _lastValidWeather;
      final unavailable =
          error.reason == WeatherFailureReason.network ||
          error.reason == WeatherFailureReason.timeout ||
          error.reason == WeatherFailureReason.server;
      if (cached != null && unavailable) {
        emit(
          WeatherReady(cached, isStale: true, refreshMessage: error.message),
        );
      } else {
        emit(WeatherFailure(error.message, error.reason));
      }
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
