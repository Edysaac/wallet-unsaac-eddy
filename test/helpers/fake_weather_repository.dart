import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

final testWeather = Weather(
  city: 'Cusco',
  temperatureC: 18.5,
  windSpeedKmh: 5.2,
  weatherCode: 3,
  condition: 'Parcialmente nublado',
  observedAt: DateTime(2026, 12, 25, 11),
);

class FakeWeatherRepository implements WeatherRepository {
  int calls = 0;
  Future<Weather> Function()? handler;
  @override
  Future<Weather> fetchCurrentWeather() async {
    calls++;
    return handler == null ? testWeather : await handler!();
  }
}
