import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/github_profile/data/repositories/github_api_profile_repository.dart';
import 'package:wallet_unsaac/features/github_profile/domain/failures/github_profile_failure.dart';

const fakeToken = 'token-de-prueba-no-valido';
Matcher reason(GithubProfileFailureReason reason) =>
    isA<GithubProfileException>().having((e) => e.reason, 'reason', reason);

void main() {
  test(
    'GET /user envía Bearer al origen HTTPS fijo y mapea solo campos necesarios',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), 'https://api.github.com/user');
        expect(request.url.queryParameters, isEmpty);
        expect(request.followRedirects, isFalse);
        expect(request.headers['Authorization'], 'Bearer $fakeToken');
        expect(request.headers['Accept'], 'application/vnd.github+json');
        expect(request.headers['X-GitHub-Api-Version'], '2026-03-10');
        expect(request.headers['User-Agent'], 'Wallet-UNSAAC-Sesion07');
        return http.Response(
          jsonEncode({
            'login': 'usuario-prueba',
            'name': null,
            'public_repos': 2,
            'email': 'privado@example.com',
            'total_private_repos': 5,
          }),
          200,
        );
      });
      addTearDown(client.close);
      final profile = await GithubApiProfileRepository(
        client: client,
        token: fakeToken,
      ).fetchProfile();
      expect(profile.login, 'usuario-prueba');
      expect(profile.name, isNull);
      expect(profile.publicRepos, 2);
      expect(profile.toString(), isNot(contains(fakeToken)));
      expect(profile.toString(), isNot(contains('privado@example.com')));
    },
  );
  for (final token in ['', '   ', 'token\r\ninvalido']) {
    test(
      'token ausente o mal configurado no envía peticiones: ${token.length}',
      () async {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response('', 200);
        });
        addTearDown(client.close);
        await expectLater(
          GithubApiProfileRepository(
            client: client,
            token: token,
          ).fetchProfile(),
          throwsA(reason(GithubProfileFailureReason.missingToken)),
        );
        expect(calls, 0);
      },
    );
  }
  for (final (status, expected) in [
    (401, GithubProfileFailureReason.unauthorized),
    (403, GithubProfileFailureReason.forbidden),
    (500, GithubProfileFailureReason.server),
    (302, GithubProfileFailureReason.unknown),
  ]) {
    test('HTTP $status no se reintenta ni expone el cuerpo recibido', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(fakeToken, status);
      });
      addTearDown(client.close);
      try {
        await GithubApiProfileRepository(
          client: client,
          token: fakeToken,
        ).fetchProfile();
        fail('Debe fallar');
      } on GithubProfileException catch (error) {
        expect(error, reason(expected));
        expect(error.toString(), isNot(contains(fakeToken)));
        if (status == 401 || status == 403) {
          expect(error.message, contains('$status'));
        }
      }
      expect(calls, 1);
    });
  }
  for (final body in [
    '{invalido',
    '[]',
    '{}',
    '{"login":"a","name":null,"public_repos":-1}',
    '{"login":"a","name":4,"public_repos":1}',
  ]) {
    test('JSON no válido se rechaza: $body', () async {
      final client = MockClient((_) async => http.Response(body, 200));
      addTearDown(client.close);
      await expectLater(
        GithubApiProfileRepository(
          client: client,
          token: fakeToken,
        ).fetchProfile(),
        throwsA(reason(GithubProfileFailureReason.invalidResponse)),
      );
    });
  }
  test(
    'timeout, red y TLS usan errores de dominio sin filtrar detalles',
    () async {
      for (final (expected, handler)
          in <(GithubProfileFailureReason, Future<http.Response> Function())>[
            (
              GithubProfileFailureReason.timeout,
              () => Completer<http.Response>().future,
            ),
            (
              GithubProfileFailureReason.network,
              () async => throw http.ClientException(fakeToken),
            ),
            (
              GithubProfileFailureReason.secureConnection,
              () async => throw const HandshakeException(),
            ),
          ]) {
        final client = MockClient((_) => handler());
        try {
          await GithubApiProfileRepository(
            client: client,
            token: fakeToken,
            timeout: const Duration(milliseconds: 5),
          ).fetchProfile();
          fail('Debe fallar');
        } on GithubProfileException catch (error) {
          expect(error, reason(expected));
          expect(error.toString(), isNot(contains(fakeToken)));
        }
        client.close();
      }
    },
  );
}
