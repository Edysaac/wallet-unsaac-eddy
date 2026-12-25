import 'package:equatable/equatable.dart';
import '../../../domain/entities/weather.dart';
import '../../../domain/failures/weather_failure.dart';

sealed class WeatherState extends Equatable {
  const WeatherState();
  @override
  List<Object?> get props => const [];
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherReady extends WeatherState {
  const WeatherReady(this.weather, {this.isStale = false, this.refreshMessage});
  final Weather weather;
  final bool isStale;
  final String? refreshMessage;
  @override
  List<Object?> get props => [weather, isStale, refreshMessage];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.message, this.reason);
  final String message;
  final WeatherFailureReason reason;
  @override
  List<Object?> get props => [message, reason];
}
