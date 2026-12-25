import '../domain/entities/weather.dart';
import '../domain/failures/weather_failure.dart';

abstract final class OpenMeteoMapper {
  static Weather fromJson(Map<String, dynamic> json, {required String city}) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) return _invalid();
    final temperature = current['temperature_2m'];
    final wind = current['wind_speed_10m'];
    final code = current['weather_code'];
    final time = current['time'];
    if (temperature is! num ||
        !temperature.isFinite ||
        wind is! num ||
        !wind.isFinite ||
        wind < 0 ||
        code is! num ||
        !code.isFinite ||
        code != code.roundToDouble() ||
        time is! String) {
      return _invalid();
    }
    final observedAt = DateTime.tryParse(time);
    if (observedAt == null) return _invalid();
    return Weather(
      city: city,
      temperatureC: temperature.toDouble(),
      windSpeedKmh: wind.toDouble(),
      weatherCode: code.toInt(),
      condition: describeWeatherCode(code.toInt()),
      observedAt: observedAt,
    );
  }

  static Never _invalid() => throw const WeatherException(
    WeatherFailureReason.invalidResponse,
    WeatherMessages.invalidResponse,
  );

  static String describeWeatherCode(int code) => switch (code) {
    0 => 'Despejado',
    1 || 2 || 3 => 'Parcialmente nublado',
    45 || 48 => 'Niebla',
    51 || 53 || 55 || 56 || 57 => 'Llovizna',
    61 || 63 || 65 || 66 || 67 => 'Lluvia',
    71 || 73 || 75 || 77 => 'Nieve',
    80 || 81 || 82 => 'Chubascos',
    85 || 86 => 'Chubascos de nieve',
    95 || 96 || 99 => 'Tormenta',
    _ => 'Variable',
  };
}
