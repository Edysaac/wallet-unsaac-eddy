import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'mocktail_weather_bloc_test.dart' show MockWeatherRepository;

void main() {
  test(
    'todos los motivos de clima producen Failure con mensaje de dominio no vacío',
    () async {
      const messages = {
        WeatherFailureReason.secureConnection: WeatherMessages.secureConnection,
        WeatherFailureReason.network: WeatherMessages.network,
        WeatherFailureReason.timeout: WeatherMessages.timeout,
        WeatherFailureReason.unauthorized: WeatherMessages.unauthorized,
        WeatherFailureReason.notFound: WeatherMessages.notFound,
        WeatherFailureReason.server: WeatherMessages.server,
        WeatherFailureReason.invalidResponse: WeatherMessages.invalidResponse,
        WeatherFailureReason.unknown: WeatherMessages.unknown,
      };
      expect(messages.keys, unorderedEquals(WeatherFailureReason.values));
      for (final entry in messages.entries) {
        expect(entry.value.trim(), isNotEmpty);
        final repository = MockWeatherRepository();
        when(
          () => repository.fetchCurrentWeather(),
        ).thenThrow(WeatherException(entry.key, entry.value));
        final bloc = WeatherBloc(repository: repository);
        try {
          final failure = bloc.stream.firstWhere(
            (state) => state is WeatherFailure,
          );
          bloc.add(const WeatherRequested());
          expect(await failure, WeatherFailure(entry.value, entry.key));
          verify(() => repository.fetchCurrentWeather()).called(1);
        } finally {
          await bloc.close();
        }
      }
    },
  );
  test('mensaje de red se conserva exactamente y distingue timeout y TLS', () {
    expect(
      WeatherMessages.network,
      'Sin conexión. Revisa tu red e inténtalo de nuevo.',
    );
    expect(WeatherMessages.network, isNot(WeatherMessages.timeout));
    expect(WeatherMessages.network, isNot(WeatherMessages.secureConnection));
  });
}
