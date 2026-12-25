import 'package:equatable/equatable.dart';

sealed class AirQualityEvent extends Equatable {
  const AirQualityEvent();
  @override
  List<Object?> get props => const [];
}

final class AirQualityRequested extends AirQualityEvent {
  const AirQualityRequested();
}

final class AirQualityRetryRequested extends AirQualityEvent {
  const AirQualityRetryRequested();
}
