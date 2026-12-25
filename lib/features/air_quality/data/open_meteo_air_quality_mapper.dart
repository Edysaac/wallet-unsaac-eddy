import '../domain/entities/air_quality.dart';
import '../domain/failures/air_quality_failure.dart';

abstract final class OpenMeteoAirQualityMapper {
  static AirQuality fromJson(
    Map<String, dynamic> json, {
    required String city,
  }) {
    final current = json['current'];
    final units = json['current_units'];
    if (current is! Map<String, dynamic> ||
        units is! Map<String, dynamic> ||
        units['pm10'] != 'μg/m³' ||
        units['pm2_5'] != 'μg/m³') {
      return _invalid();
    }
    final pm10 = current['pm10'];
    final pm25 = current['pm2_5'];
    final time = current['time'];
    if (pm10 is! num ||
        !pm10.isFinite ||
        pm10 < 0 ||
        pm25 is! num ||
        !pm25.isFinite ||
        pm25 < 0 ||
        time is! String) {
      return _invalid();
    }
    final date = DateTime.tryParse(time);
    if (date == null) return _invalid();
    return AirQuality(
      city: city,
      pm10: pm10.toDouble(),
      pm25: pm25.toDouble(),
      observedAt: date,
    );
  }

  static Never _invalid() => throw const AirQualityException(
    AirQualityFailureReason.invalidResponse,
    AirQualityMessages.invalidResponse,
  );
}
