import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/air_quality/domain/failures/air_quality_failure.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_bloc.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_event.dart';
import 'package:wallet_unsaac/features/air_quality/presentation/blocs/air_quality/air_quality_state.dart';
import 'helpers/fake_air_quality_repository.dart';

void main() {
  late FakeAirQualityRepository repository;
  setUp(() => repository = FakeAirQualityRepository());
  blocTest<AirQualityBloc, AirQualityState>(
    'sin consulta al construir',
    build: () => AirQualityBloc(repository: repository),
    expect: () => [],
    verify: (_) => expect(repository.calls, 0),
  );
  blocTest<AirQualityBloc, AirQualityState>(
    'Loading y Ready',
    build: () => AirQualityBloc(repository: repository),
    act: (bloc) => bloc.add(const AirQualityRequested()),
    expect: () => [const AirQualityLoading(), AirQualityReady(testAirQuality)],
  );
  blocTest<AirQualityBloc, AirQualityState>(
    'error y recuperación manual',
    build: () {
      repository.handler = () async {
        if (repository.calls == 1) {
          throw const AirQualityException(
            AirQualityFailureReason.network,
            AirQualityMessages.network,
          );
        }
        return testAirQuality;
      };
      return AirQualityBloc(repository: repository);
    },
    act: (bloc) async {
      final error = bloc.stream.firstWhere((s) => s is AirQualityFailure);
      bloc.add(const AirQualityRequested());
      await error;
      bloc.add(const AirQualityRetryRequested());
    },
    expect: () => [
      const AirQualityLoading(),
      const AirQualityFailure(
        AirQualityMessages.network,
        AirQualityFailureReason.network,
      ),
      const AirQualityLoading(),
      AirQualityReady(testAirQuality),
    ],
  );
}
