import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'helpers/fake_weather_repository.dart';

Future<WeatherState> request(WeatherBloc bloc, {bool retry = false}) {
  final done = bloc.stream.firstWhere(
    (s) => s is WeatherReady || s is WeatherFailure,
  );
  bloc.add(retry ? const WeatherRetryRequested() : const WeatherRequested());
  return done;
}

final updatedWeather = Weather(
  city: 'Cusco',
  temperatureC: 20,
  windSpeedKmh: 6,
  weatherCode: 0,
  condition: 'Despejado',
  observedAt: DateTime(2026, 12, 25, 12),
);

void main() {
  for (final reason in [
    WeatherFailureReason.network,
    WeatherFailureReason.timeout,
    WeatherFailureReason.server,
  ]) {
    test(
      '$reason conserva el último dato y fecha con marca desactualizado',
      () async {
        final repository = FakeWeatherRepository();
        final bloc = WeatherBloc(repository: repository);
        expect(await request(bloc), WeatherReady(testWeather));
        repository.handler = () async =>
            throw WeatherException(reason, 'Servicio no disponible.');
        final cached = await request(bloc) as WeatherReady;
        expect(cached.isStale, isTrue);
        expect(cached.refreshMessage, 'Servicio no disponible.');
        expect(cached.weather, same(testWeather));
        expect(cached.weather.observedAt, DateTime(2026, 12, 25, 11));
        expect(cached, isNot(WeatherReady(testWeather)));
        final again = await request(bloc, retry: true) as WeatherReady;
        expect(again.weather, same(testWeather));
        expect(again.isStale, isTrue);
        repository.handler = () async => updatedWeather;
        final recovered = await request(bloc, retry: true) as WeatherReady;
        expect(recovered.weather, updatedWeather);
        expect(recovered.isStale, isFalse);
        expect(recovered.refreshMessage, isNull);
        await bloc.close();
      },
    );
  }

  test('sin respuesta válida previa no inventa dato en caché', () async {
    final repository = FakeWeatherRepository()
      ..handler = () async => throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    final bloc = WeatherBloc(repository: repository);
    expect(
      await request(bloc),
      const WeatherFailure(
        WeatherMessages.network,
        WeatherFailureReason.network,
      ),
    );
    expect(await request(bloc, retry: true), isA<WeatherFailure>());
    await bloc.close();
  });

  test('JSON, credenciales y TLS inválidos no se ocultan con caché', () async {
    final repository = FakeWeatherRepository();
    final bloc = WeatherBloc(repository: repository);
    await request(bloc);
    for (final reason in [
      WeatherFailureReason.invalidResponse,
      WeatherFailureReason.unauthorized,
      WeatherFailureReason.secureConnection,
    ]) {
      repository.handler = () async =>
          throw WeatherException(reason, 'Error de configuración.');
      final result = await request(bloc);
      expect(result, WeatherFailure('Error de configuración.', reason));
    }
    // Un error no destruye el último dato válido.
    repository.handler = () async => throw const WeatherException(
      WeatherFailureReason.network,
      WeatherMessages.network,
    );
    expect((await request(bloc) as WeatherReady).weather, testWeather);
    await bloc.close();
  });

  test(
    'solo conserva la respuesta válida más reciente y se pierde al cerrar el Bloc',
    () async {
      final repository = FakeWeatherRepository();
      final bloc = WeatherBloc(repository: repository);
      await request(bloc);
      repository.handler = () async => updatedWeather;
      await request(bloc);
      repository.handler = () async => throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
      expect((await request(bloc) as WeatherReady).weather, updatedWeather);
      await bloc.close();
      final restarted = WeatherBloc(repository: repository);
      expect(await request(restarted), isA<WeatherFailure>());
      await restarted.close();
    },
  );

  testWidgets('UI distingue respuesta en línea, caché sin red y recuperación', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeWeatherRepository();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => WeatherBloc(repository: repository),
        child: const MaterialApp(home: Scaffold(body: WeatherCard())),
      ),
    );
    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    expect(find.text('Respuesta en línea'), findsOneWidget);
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(find.text('Desactualizado · dato en caché'), findsNothing);
    repository.handler = () async => throw const WeatherException(
      WeatherFailureReason.network,
      WeatherMessages.network,
    );
    await tester.tap(find.text('Actualizar clima'));
    await tester.pumpAndSettle();
    expect(find.text('18.5 °C'), findsOneWidget);
    expect(find.text('Desactualizado · dato en caché'), findsOneWidget);
    expect(find.text(WeatherMessages.network), findsOneWidget);
    expect(
      find.text('Observación: 25/12/2026 11:00 · Cusco (UTC−5)'),
      findsOneWidget,
    );
    expect(find.text('Respuesta en línea'), findsNothing);
    expect(find.text('Reintentar clima'), findsOneWidget);
    repository.handler = () async => updatedWeather;
    await tester.tap(find.text('Reintentar clima'));
    await tester.pumpAndSettle();
    expect(find.text('Respuesta en línea'), findsOneWidget);
    expect(find.text('20.0 °C'), findsOneWidget);
    expect(
      find.text('Observación: 25/12/2026 12:00 · Cusco (UTC−5)'),
      findsOneWidget,
    );
    expect(find.text('Desactualizado · dato en caché'), findsNothing);
    expect(find.text(WeatherMessages.network), findsNothing);
    expect(find.text('Actualizar clima'), findsOneWidget);
  });
}
