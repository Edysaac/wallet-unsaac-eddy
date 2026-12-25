import 'package:equatable/equatable.dart';
import '../../../domain/entities/air_quality.dart';
import '../../../domain/failures/air_quality_failure.dart';

sealed class AirQualityState extends Equatable {
  const AirQualityState();
  @override
  List<Object?> get props => const [];
}

final class AirQualityInitial extends AirQualityState {
  const AirQualityInitial();
}

final class AirQualityLoading extends AirQualityState {
  const AirQualityLoading();
}

final class AirQualityReady extends AirQualityState {
  const AirQualityReady(this.quality);
  final AirQuality quality;
  @override
  List<Object?> get props => [quality];
}

final class AirQualityFailure extends AirQualityState {
  const AirQualityFailure(this.message, this.reason);
  final String message;
  final AirQualityFailureReason reason;
  @override
  List<Object?> get props => [message, reason];
}
