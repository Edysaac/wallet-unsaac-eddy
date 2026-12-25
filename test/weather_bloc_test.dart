import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'helpers/fake_weather_repository.dart';

void main() {
  late FakeWeatherRepository repository;
  setUp(() => repository = FakeWeatherRepository());
  blocTest<WeatherBloc, WeatherState>(
    'no consulta al construir',
    build: () => WeatherBloc(repository: repository),
    expect: () => [],
    verify: (_) => expect(repository.calls, 0),
  );
  blocTest<WeatherBloc, WeatherState>(
    'consulta: Loading y Ready',
    build: () => WeatherBloc(repository: repository),
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [const WeatherLoading(), WeatherReady(testWeather)],
  );
  blocTest<WeatherBloc, WeatherState>(
    'error tipado y reintento manual exitoso',
    build: () {
      repository.handler = () async {
        if (repository.calls == 1) {
          throw const WeatherException(
            WeatherFailureReason.network,
            WeatherMessages.network,
          );
        }
        return testWeather;
      };
      return WeatherBloc(repository: repository);
    },
    act: (bloc) async {
      final failed = bloc.stream.firstWhere((s) => s is WeatherFailure);
      bloc.add(const WeatherRequested());
      await failed;
      bloc.add(const WeatherRetryRequested());
    },
    expect: () => [
      const WeatherLoading(),
      const WeatherFailure(
        WeatherMessages.network,
        WeatherFailureReason.network,
      ),
      const WeatherLoading(),
      WeatherReady(testWeather),
    ],
    verify: (_) => expect(repository.calls, 2),
  );
  blocTest<WeatherBloc, WeatherState>(
    'error no tipado no expone detalles internos',
    build: () {
      repository.handler = () async => throw Exception('detalle interno');
      return WeatherBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [
      const WeatherLoading(),
      const WeatherFailure(
        WeatherMessages.unknown,
        WeatherFailureReason.unknown,
      ),
    ],
  );
  test(
    'eventos repetidos durante una consulta no duplican peticiones',
    () async {
      final pending = Completer<Weather>();
      repository.handler = () => pending.future;
      final bloc = WeatherBloc(repository: repository);
      final loading = bloc.stream.firstWhere((s) => s is WeatherLoading);
      bloc.add(const WeatherRequested());
      await loading;
      bloc.add(const WeatherRequested());
      bloc.add(const WeatherRetryRequested());
      await Future<void>.delayed(Duration.zero);
      expect(repository.calls, 1);
      final ready = bloc.stream.firstWhere((s) => s is WeatherReady);
      pending.complete(testWeather);
      await ready;
      await bloc.close();
    },
  );
}
