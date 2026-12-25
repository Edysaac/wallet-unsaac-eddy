import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

Map<String, dynamic> payload() => {
  'current': {
    'time': '2026-12-25T11:00',
    'temperature_2m': 18.5,
    'wind_speed_10m': 5,
    'weather_code': 3,
  },
};
Matcher reason(WeatherFailureReason value) =>
    isA<WeatherException>().having((e) => e.reason, 'reason', value);

void main() {
  test(
    'fallo TLS tiene mensaje específico y no se reintenta automáticamente',
    () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        throw const HandshakeException('certificate verification');
      });
      addTearDown(client.close);
      await expectLater(
        OpenMeteoWeatherRepository(client: client).fetchCurrentWeather(),
        throwsA(reason(WeatherFailureReason.secureConnection)),
      );
      expect(calls, 1);
    },
  );
  test(
    '200: Uri, parámetros, cabecera y JSON real se convierten al dominio',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/v1/forecast');
        expect(request.url.queryParameters['latitude'], '-13.5318');
        expect(request.url.queryParameters['longitude'], '-71.9675');
        expect(request.url.queryParameters['timezone'], 'America/Lima');
        expect(
          request.url.queryParameters['current'],
          contains('weather_code'),
        );
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(jsonEncode(payload()), 200);
      });
      addTearDown(client.close);
      final weather = await OpenMeteoWeatherRepository(
        client: client,
      ).fetchCurrentWeather();
      expect(weather.city, 'Cusco');
      expect(weather.temperatureC, 18.5);
      expect(weather.windSpeedKmh, 5);
      expect(weather.condition, 'Parcialmente nublado');
      expect(weather.observedAt, DateTime(2026, 12, 25, 11));
    },
  );

  test(
    '500 transitorio reintenta una vez y acepta la respuesta posterior',
    () async {
      var calls = 0;
      final client = MockClient(
        (_) async => ++calls == 1
            ? http.Response('', 500)
            : http.Response(jsonEncode(payload()), 200),
      );
      addTearDown(client.close);
      final repo = OpenMeteoWeatherRepository(
        client: client,
        retryDelay: Duration.zero,
      );
      expect((await repo.fetchCurrentWeather()).temperatureC, 18.5);
      expect(calls, 2);
    },
  );

  for (final (status, failure, attempts) in [
    (401, WeatherFailureReason.unauthorized, 1),
    (403, WeatherFailureReason.unauthorized, 1),
    (404, WeatherFailureReason.notFound, 1),
    (400, WeatherFailureReason.unknown, 1),
    (500, WeatherFailureReason.server, 2),
    (503, WeatherFailureReason.server, 2),
  ]) {
    test(
      'HTTP $status: clasificación y límite de $attempts intentos',
      () async {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response('no es JSON', status);
        });
        addTearDown(client.close);
        final repo = OpenMeteoWeatherRepository(
          client: client,
          retryDelay: Duration.zero,
        );
        await expectLater(repo.fetchCurrentWeather(), throwsA(reason(failure)));
        expect(calls, attempts);
      },
    );
  }

  for (final body in [
    '{malformed',
    '[]',
    '{}',
    '{"current":{"temperature_2m":"18","wind_speed_10m":5,"weather_code":3,"time":"2026-12-25T11:00"}}',
    '{"current":{"temperature_2m":18,"wind_speed_10m":5,"weather_code":3,"time":"fecha inválida"}}',
  ]) {
    test('JSON inválido sin reintento: $body', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(body, 200);
      });
      addTearDown(client.close);
      await expectLater(
        OpenMeteoWeatherRepository(client: client).fetchCurrentWeather(),
        throwsA(reason(WeatherFailureReason.invalidResponse)),
      );
      expect(calls, 1);
    });
  }

  test('timeout acotado incluso cuando el cliente no completa', () async {
    var calls = 0;
    final client = MockClient((_) {
      calls++;
      return Completer<http.Response>().future;
    });
    addTearDown(client.close);
    final repo = OpenMeteoWeatherRepository(
      client: client,
      timeout: const Duration(milliseconds: 5),
      retryDelay: Duration.zero,
    );
    await expectLater(
      repo.fetchCurrentWeather(),
      throwsA(reason(WeatherFailureReason.timeout)),
    );
    expect(calls, 2);
  });

  test(
    'red caída: error de dominio tras un único reintento automático',
    () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        throw http.ClientException('sin red');
      });
      addTearDown(client.close);
      await expectLater(
        OpenMeteoWeatherRepository(
          client: client,
          retryDelay: Duration.zero,
        ).fetchCurrentWeather(),
        throwsA(reason(WeatherFailureReason.network)),
      );
      expect(calls, 2);
    },
  );

  test('mapper rechaza números no finitos y códigos fraccionarios', () {
    for (final (field, value) in [
      ('temperature_2m', double.nan),
      ('wind_speed_10m', -1),
      ('weather_code', 3.5),
    ]) {
      final json = payload();
      (json['current'] as Map<String, dynamic>)[field] = value;
      expect(
        () => OpenMeteoMapper.fromJson(json, city: 'Cusco'),
        throwsA(reason(WeatherFailureReason.invalidResponse)),
      );
    }
  });
}
