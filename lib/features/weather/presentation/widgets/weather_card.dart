import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import '../blocs/weather/weather_bloc.dart';
import '../blocs/weather/weather_event.dart';
import '../blocs/weather/weather_state.dart';

/// La construcción no inicia peticiones: solo los botones consultan el clima.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: BlocBuilder<WeatherBloc, WeatherState>(
        builder: (context, state) {
          final bloc = context.read<WeatherBloc>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.cloud_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Clima en ${ApiConfig.cuscoName}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const Text('Fuente: Open-Meteo'),
              const SizedBox(height: 14),
              switch (state) {
                WeatherInitial() => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Consulta el clima sin interrumpir tu billetera.',
                    ),
                    TextButton.icon(
                      onPressed: () => bloc.add(const WeatherRequested()),
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: const Text('Consultar clima'),
                    ),
                  ],
                ),
                WeatherLoading() => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Consultando clima',
                    ),
                  ),
                ),
                WeatherReady(
                  :final weather,
                  :final isStale,
                  :final refreshMessage,
                ) =>
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isStale ? Icons.history : Icons.cloud_done_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isStale
                                  ? 'Desactualizado · dato en caché'
                                  : 'Respuesta en línea',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isStale && refreshMessage != null)
                        Text(refreshMessage),
                      const SizedBox(height: 8),
                      Text(
                        '${weather.temperatureC.toStringAsFixed(1)} °C',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(weather.condition),
                      Text(
                        'Viento: ${weather.windSpeedKmh.toStringAsFixed(1)} km/h',
                      ),
                      Text(
                        'Observación: ${_date(weather.observedAt)} · Cusco (UTC−5)',
                      ),
                      TextButton.icon(
                        onPressed: () => bloc.add(
                          isStale
                              ? const WeatherRetryRequested()
                              : const WeatherRequested(),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          isStale ? 'Reintentar clima' : 'Actualizar clima',
                        ),
                      ),
                    ],
                  ),
                WeatherFailure(:final message) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => bloc.add(const WeatherRetryRequested()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              },
            ],
          );
        },
      ),
    ),
  );

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
