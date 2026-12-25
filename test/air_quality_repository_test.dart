import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/air_quality/data/repositories/open_meteo_air_quality_repository.dart';
import 'package:wallet_unsaac/features/air_quality/domain/failures/air_quality_failure.dart';

Map<String, dynamic> payload() => {
  'current_units': {'pm10': 'μg/m³', 'pm2_5': 'μg/m³'},
  'current': {'time': '2026-12-25T11:00', 'pm10': 1.5, 'pm2_5': 1},
};
Matcher reason(AirQualityFailureReason value) =>
    isA<AirQualityException>().having((e) => e.reason, 'reason', value);

void main() {
  test(
    '200: segundo endpoint sin clave, parámetros y unidades correctos',
    () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'air-quality-api.open-meteo.com');
        expect(request.url.path, '/v1/air-quality');
        expect(request.url.queryParameters['latitude'], '-13.5318');
        expect(request.url.queryParameters['longitude'], '-71.9675');
        expect(request.url.queryParameters['current'], 'pm10,pm2_5');
        expect(request.url.queryParameters['domains'], 'cams_global');
        expect(request.url.queryParameters['timezone'], 'America/Lima');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          jsonEncode(payload()),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final quality = await OpenMeteoAirQualityRepository(
        client: client,
      ).fetchCurrentAirQuality();
      expect(quality.city, 'Cusco');
      expect(quality.pm10, 1.5);
      expect(quality.pm25, 1);
      expect(quality.observedAt, DateTime(2026, 12, 25, 11));
    },
  );
  test('500 recuperable: un reintento automático', () async {
    var calls = 0;
    final client = MockClient(
      (_) async => ++calls == 1
          ? http.Response('', 500)
          : http.Response.bytes(utf8.encode(jsonEncode(payload())), 200),
    );
    addTearDown(client.close);
    expect(
      (await OpenMeteoAirQualityRepository(
        client: client,
        retryDelay: Duration.zero,
      ).fetchCurrentAirQuality()).pm25,
      1,
    );
    expect(calls, 2);
  });
  for (final (status, failure, attempts) in [
    (401, AirQualityFailureReason.unauthorized, 1),
    (404, AirQualityFailureReason.notFound, 1),
    (503, AirQualityFailureReason.server, 2),
  ]) {
    test('HTTP $status clasificado con máximo $attempts intentos', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('error', status);
      });
      addTearDown(client.close);
      await expectLater(
        OpenMeteoAirQualityRepository(
          client: client,
          retryDelay: Duration.zero,
        ).fetchCurrentAirQuality(),
        throwsA(reason(failure)),
      );
      expect(calls, attempts);
    });
  }
  for (final body in [
    '{invalid',
    '[]',
    '{}',
    jsonEncode({
      ...payload(),
      'current': {'time': 'invalid', 'pm10': 1, 'pm2_5': 1},
    }),
    jsonEncode({
      ...payload(),
      'current': {'time': '2026-12-25T11:00', 'pm10': -1, 'pm2_5': null},
    }),
    jsonEncode({
      ...payload(),
      'current_units': {'pm10': 'mg/m³', 'pm2_5': 'mg/m³'},
    }),
  ]) {
    test(
      'estructura, valores o unidades inválidas no se muestran: $body',
      () async {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response.bytes(utf8.encode(body), 200);
        });
        addTearDown(client.close);
        await expectLater(
          OpenMeteoAirQualityRepository(
            client: client,
          ).fetchCurrentAirQuality(),
          throwsA(reason(AirQualityFailureReason.invalidResponse)),
        );
        expect(calls, 1);
      },
    );
  }
  test('timeout y red tienen intentos acotados; TLS no se reintenta', () async {
    for (final (failure, handler, expected)
        in <(AirQualityFailureReason, Future<http.Response> Function(), int)>[
          (
            AirQualityFailureReason.timeout,
            () => Completer<http.Response>().future,
            2,
          ),
          (
            AirQualityFailureReason.network,
            () async => throw http.ClientException('offline'),
            2,
          ),
          (
            AirQualityFailureReason.secureConnection,
            () async => throw const HandshakeException(),
            1,
          ),
        ]) {
      var calls = 0;
      final client = MockClient((_) {
        calls++;
        return handler();
      });
      await expectLater(
        OpenMeteoAirQualityRepository(
          client: client,
          timeout: const Duration(milliseconds: 5),
          retryDelay: Duration.zero,
        ).fetchCurrentAirQuality(),
        throwsA(reason(failure)),
      );
      expect(calls, expected);
      client.close();
    }
  });
}
