import 'package:equatable/equatable.dart';

/// Concentraciones modeladas por CAMS, no mediciones de una estación local.
class AirQuality extends Equatable {
  const AirQuality({
    required this.city,
    required this.pm10,
    required this.pm25,
    required this.observedAt,
  });
  final String city;
  final double pm10;
  final double pm25;
  final DateTime observedAt;

  @override
  List<Object?> get props => [city, pm10, pm25, observedAt];
}
