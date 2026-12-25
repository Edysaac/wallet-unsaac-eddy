import 'package:wallet_unsaac/features/air_quality/domain/entities/air_quality.dart';
import 'package:wallet_unsaac/features/air_quality/domain/repositories/air_quality_repository.dart';

final testAirQuality = AirQuality(
  city: 'Cusco',
  pm10: 1.5,
  pm25: 1,
  observedAt: DateTime(2026, 12, 25, 11),
);

class FakeAirQualityRepository implements AirQualityRepository {
  int calls = 0;
  Future<AirQuality> Function()? handler;
  @override
  Future<AirQuality> fetchCurrentAirQuality() async {
    calls++;
    return handler == null ? testAirQuality : await handler!();
  }
}
