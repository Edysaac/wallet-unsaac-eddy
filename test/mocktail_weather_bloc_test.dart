import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'helpers/fake_weather_repository.dart' show testWeather;

class MockWeatherRepository extends Mock implements WeatherRepository {}

void main() {
  late MockWeatherRepository repository;
  setUp(() => repository = MockWeatherRepository());
  blocTest<WeatherBloc, WeatherState>(
    'mocktail: clima exitoso sin consultar Open-Meteo',
    build: () {
      when(
        () => repository.fetchCurrentWeather(),
      ).thenAnswer((_) async => testWeather);
      return WeatherBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [const WeatherLoading(), WeatherReady(testWeather)],
    verify: (_) => verify(() => repository.fetchCurrentWeather()).called(1),
  );
  blocTest<WeatherBloc, WeatherState>(
    'mocktail: timeout inicial produce motivo y mensaje correctos',
    build: () {
      when(() => repository.fetchCurrentWeather()).thenThrow(
        const WeatherException(
          WeatherFailureReason.timeout,
          WeatherMessages.timeout,
        ),
      );
      return WeatherBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [
      const WeatherLoading(),
      const WeatherFailure(
        WeatherMessages.timeout,
        WeatherFailureReason.timeout,
      ),
    ],
    verify: (_) => verify(() => repository.fetchCurrentWeather()).called(1),
  );
}
