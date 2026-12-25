import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import '../blocs/air_quality/air_quality_bloc.dart';
import '../blocs/air_quality/air_quality_event.dart';
import '../blocs/air_quality/air_quality_state.dart';

class AirQualityCard extends StatelessWidget {
  const AirQualityCard({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: BlocBuilder<AirQualityBloc, AirQualityState>(
        builder: (context, state) {
          final bloc = context.read<AirQualityBloc>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.air),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Calidad del aire en ${ApiConfig.cuscoName}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const Text('Fuente: Open-Meteo · CAMS'),
              const SizedBox(height: 14),
              switch (state) {
                AirQualityInitial() => TextButton.icon(
                  onPressed: () => bloc.add(const AirQualityRequested()),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Consultar aire'),
                ),
                AirQualityLoading() => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Consultando calidad del aire',
                    ),
                  ),
                ),
                AirQualityReady(:final quality) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'PM2.5: ${quality.pm25.toStringAsFixed(1)} μg/m³',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text('PM10: ${quality.pm10.toStringAsFixed(1)} μg/m³'),
                    Text(
                      'Dato modelado: ${quality.observedAt.day.toString().padLeft(2, '0')}/${quality.observedAt.month.toString().padLeft(2, '0')}/${quality.observedAt.year} ${quality.observedAt.hour.toString().padLeft(2, '0')}:${quality.observedAt.minute.toString().padLeft(2, '0')} · UTC−5',
                    ),
                    const Text(
                      'CAMS global · no es una medición de estación local.',
                    ),
                    TextButton.icon(
                      onPressed: () => bloc.add(const AirQualityRequested()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Actualizar aire'),
                    ),
                  ],
                ),
                AirQualityFailure(:final message) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          bloc.add(const AirQualityRetryRequested()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar aire'),
                    ),
                  ],
                ),
              },
              const ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('Fuente y licencia'),
                children: [
                  SelectableText(
                    'Datos: Open-Meteo / Copernicus Atmosphere Monitoring Service (CAMS). Proveedor CAMS ENSEMBLE y CAMS global; para Cusco se usa CAMS global. Valores redondeados a un decimal.\nhttps://open-meteo.com/en/docs/air-quality-api\nLicencia de datos: CC BY 4.0\nhttps://creativecommons.org/licenses/by/4.0/',
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}
