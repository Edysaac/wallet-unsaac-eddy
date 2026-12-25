import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException, TlsException;
import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import '../../domain/entities/air_quality.dart';
import '../../domain/failures/air_quality_failure.dart';
import '../../domain/repositories/air_quality_repository.dart';
import '../open_meteo_air_quality_mapper.dart';

class OpenMeteoAirQualityRepository implements AirQualityRepository {
  OpenMeteoAirQualityRepository({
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
    final base = Uri.parse(ApiConfig.airQualityBaseUrl);
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r"/+$"), "")}/v1/air-quality',
      queryParameters: {
        'latitude': ApiConfig.cuscoLatitude.toString(),
        'longitude': ApiConfig.cuscoLongitude.toString(),
        'current': 'pm10,pm2_5',
        'timezone': 'America/Lima',
        'domains': 'cams_global',
      },
    );
  }

  /// Un intento inicial y, por defecto, un único reintento transitorio.
  @override
  Future<AirQuality> fetchCurrentAirQuality() async {
    var attempt = 0;
    while (true) {
      try {
        return await _fetchOnce();
      } on AirQualityException catch (error) {
        final transient =
            error.reason == AirQualityFailureReason.network ||
            error.reason == AirQualityFailureReason.timeout ||
            error.reason == AirQualityFailureReason.server;
        if (!transient || attempt >= maxRetries) rethrow;
        attempt++;
        if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
      }
    }
  }

  Future<AirQuality> _fetchOnce() async {
    try {
      final response = await _client
          .get(_endpoint, headers: {'Accept': 'application/json'})
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _statusError(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const AirQualityException(
          AirQualityFailureReason.invalidResponse,
          AirQualityMessages.invalidResponse,
        );
      }
      return OpenMeteoAirQualityMapper.fromJson(
        decoded,
        city: ApiConfig.cuscoName,
      );
    } on TimeoutException {
      throw const AirQualityException(
        AirQualityFailureReason.timeout,
        AirQualityMessages.timeout,
      );
    } on TlsException {
      throw const AirQualityException(
        AirQualityFailureReason.secureConnection,
        AirQualityMessages.secureConnection,
      );
    } on SocketException {
      throw const AirQualityException(
        AirQualityFailureReason.network,
        AirQualityMessages.network,
      );
    } on http.ClientException {
      throw const AirQualityException(
        AirQualityFailureReason.network,
        AirQualityMessages.network,
      );
    } on FormatException {
      throw const AirQualityException(
        AirQualityFailureReason.invalidResponse,
        AirQualityMessages.invalidResponse,
      );
    }
  }

  AirQualityException _statusError(int status) => switch (status) {
    401 || 403 => const AirQualityException(
      AirQualityFailureReason.unauthorized,
      AirQualityMessages.unauthorized,
    ),
    404 => const AirQualityException(
      AirQualityFailureReason.notFound,
      AirQualityMessages.notFound,
    ),
    >= 500 && <= 599 => const AirQualityException(
      AirQualityFailureReason.server,
      AirQualityMessages.server,
    ),
    _ => AirQualityException(
      AirQualityFailureReason.unknown,
      '${AirQualityMessages.unknown} (HTTP $status)',
    ),
  };

  /// No cierra clientes inyectados, cuyo ciclo de vida controla el llamador.
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
