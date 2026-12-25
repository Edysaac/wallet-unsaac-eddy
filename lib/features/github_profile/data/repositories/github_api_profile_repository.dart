import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException, TlsException;
import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import '../../domain/entities/github_profile.dart';
import '../../domain/failures/github_profile_failure.dart';
import '../../domain/repositories/github_profile_repository.dart';
import '../github_profile_mapper.dart';

/// GET de solo lectura; origen HTTPS fijo y sin redirecciones de credenciales.
class GithubApiProfileRepository implements GithubProfileRepository {
  GithubApiProfileRepository({
    http.Client? client,
    String token = ApiConfig.githubApiToken,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _token = token.trim();
  final http.Client _client;
  final bool _ownsClient;
  final String _token;
  final Duration timeout;

  @override
  Future<GithubProfile> fetchProfile() async {
    if (_token.isEmpty || _token.contains(RegExp(r'[\r\n]'))) {
      throw const GithubProfileException(
        GithubProfileFailureReason.missingToken,
        GithubProfileMessages.missingToken,
      );
    }
    try {
      final request = http.Request('GET', Uri.https('api.github.com', '/user'))
        ..followRedirects = false
        ..headers.addAll({
          'Accept': 'application/vnd.github+json',
          'Authorization': 'Bearer $_token',
          'X-GitHub-Api-Version': '2026-03-10',
          'User-Agent': 'Wallet-UNSAAC-Sesion07',
        });
      final response = await _send(request).timeout(timeout);
      if (response.statusCode != 200) throw _statusError(response.statusCode);
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>) {
        throw const GithubProfileException(
          GithubProfileFailureReason.invalidResponse,
          GithubProfileMessages.invalidResponse,
        );
      }
      return GithubProfileMapper.fromJson(json);
    } on TimeoutException {
      throw const GithubProfileException(
        GithubProfileFailureReason.timeout,
        GithubProfileMessages.timeout,
      );
    } on TlsException {
      throw const GithubProfileException(
        GithubProfileFailureReason.secureConnection,
        GithubProfileMessages.secureConnection,
      );
    } on SocketException {
      throw const GithubProfileException(
        GithubProfileFailureReason.network,
        GithubProfileMessages.network,
      );
    } on http.ClientException {
      throw const GithubProfileException(
        GithubProfileFailureReason.network,
        GithubProfileMessages.network,
      );
    } on FormatException {
      throw const GithubProfileException(
        GithubProfileFailureReason.invalidResponse,
        GithubProfileMessages.invalidResponse,
      );
    }
  }

  Future<http.Response> _send(http.Request request) async =>
      http.Response.fromStream(await _client.send(request));

  GithubProfileException _statusError(int status) => switch (status) {
    401 => const GithubProfileException(
      GithubProfileFailureReason.unauthorized,
      GithubProfileMessages.unauthorized,
    ),
    403 => const GithubProfileException(
      GithubProfileFailureReason.forbidden,
      GithubProfileMessages.forbidden,
    ),
    >= 500 && <= 599 => const GithubProfileException(
      GithubProfileFailureReason.server,
      GithubProfileMessages.server,
    ),
    _ => const GithubProfileException(
      GithubProfileFailureReason.unknown,
      GithubProfileMessages.unknown,
    ),
  };

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
