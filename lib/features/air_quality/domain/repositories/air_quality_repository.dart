import '../entities/air_quality.dart';

abstract interface class AirQualityRepository {
  Future<AirQuality> fetchCurrentAirQuality();
}
