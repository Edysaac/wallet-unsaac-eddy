import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException, TlsException;
import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import '../../domain/entities/weather.dart';
import '../../domain/failures/weather_failure.dart';
import '../../domain/repositories/weather_repository.dart';
import '../open_meteo_mapper.dart';

class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : assert(maxRetries >= 0),
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _endpoint = endpoint ?? _defaultEndpoint();

  final http.Client _client;
  final bool _ownsClient;
  final Uri _endpoint;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  static Uri _defaultEndpoint() {
    final base = Uri.parse(ApiConfig.openMeteoBaseUrl);
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r"/+$"), "")}/v1/forecast',
      queryParameters: {
        'latitude': ApiConfig.cuscoLatitude.toString(),
        'longitude': ApiConfig.cuscoLongitude.toString(),
        'current':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'timezone': 'America/Lima',
      },
    );
  }

  /// Un intento inicial y, por defecto, un único reintento transitorio.
  @override
  Future<Weather> fetchCurrentWeather() async {
    var attempt = 0;
    while (true) {
      try {
        return await _fetchOnce();
      } on WeatherException catch (error) {
        final transient =
            error.reason == WeatherFailureReason.network ||
            error.reason == WeatherFailureReason.timeout ||
            error.reason == WeatherFailureReason.server;
        if (!transient || attempt >= maxRetries) rethrow;
        attempt++;
        if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
      }
    }
  }

  Future<Weather> _fetchOnce() async {
    try {
      final response = await _client
          .get(
            _endpoint,
            headers: {
              'Accept': 'application/json',
              if (ApiConfig.openMeteoApiKey.isNotEmpty)
                'Authorization': 'Bearer ${ApiConfig.openMeteoApiKey}',
            },
          )
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _statusError(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const WeatherException(
          WeatherFailureReason.invalidResponse,
          WeatherMessages.invalidResponse,
        );
      }
      return OpenMeteoMapper.fromJson(decoded, city: ApiConfig.cuscoName);
    } on TimeoutException {
      throw const WeatherException(
        WeatherFailureReason.timeout,
        WeatherMessages.timeout,
      );
    } on TlsException {
      throw const WeatherException(
        WeatherFailureReason.secureConnection,
        WeatherMessages.secureConnection,
      );
    } on SocketException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on http.ClientException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on FormatException {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
  }

  WeatherException _statusError(int status) => switch (status) {
    401 || 403 => const WeatherException(
      WeatherFailureReason.unauthorized,
      WeatherMessages.unauthorized,
    ),
    404 => const WeatherException(
      WeatherFailureReason.notFound,
      WeatherMessages.notFound,
    ),
    >= 500 && <= 599 => const WeatherException(
      WeatherFailureReason.server,
      WeatherMessages.server,
    ),
    _ => WeatherException(
      WeatherFailureReason.unknown,
      '${WeatherMessages.unknown} (HTTP $status)',
    ),
  };

  /// No cierra clientes inyectados, cuyo ciclo de vida controla el llamador.
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
