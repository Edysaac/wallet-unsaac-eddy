import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/air_quality/data/repositories/open_meteo_air_quality_repository.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';

void main() {
  test(
    'clima utiliza URL y clave inyectadas sin consultar la red real',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.host, Uri.parse(ApiConfig.openMeteoBaseUrl).host);
        expect(request.url.path, '/v1/forecast');
        expect(
          request.headers['Authorization'],
          ApiConfig.openMeteoApiKey.isEmpty
              ? isNull
              : 'Bearer ${ApiConfig.openMeteoApiKey}',
        );
        return http.Response(
          jsonEncode({
            'current': {
              'temperature_2m': 18,
              'wind_speed_10m': 4,
              'weather_code': 0,
              'time': '2026-12-27T12:00',
            },
          }),
          200,
        );
      });
      final repository = OpenMeteoWeatherRepository(client: client);
      final result = await repository.fetchCurrentWeather();
      expect(result.temperatureC, 18);
      expect(requests, 1);
      client.close();
    },
  );
  test(
    'aire utiliza su URL inyectada y no recibe la clave del servicio de clima',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.host, Uri.parse(ApiConfig.airQualityBaseUrl).host);
        expect(request.url.path, '/v1/air-quality');
        expect(request.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode({
            'current': {'pm10': 15, 'pm2_5': 7, 'time': '2026-12-27T12:00'},
            'current_units': {'pm10': 'μg/m³', 'pm2_5': 'μg/m³'},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final repository = OpenMeteoAirQualityRepository(client: client);
      final result = await repository.fetchCurrentAirQuality();
      expect(result.pm10, 15);
      expect(requests, 1);
      client.close();
    },
  );
}
