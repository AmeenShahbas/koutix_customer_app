import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

enum LocationStatus {
  initial,
  requesting,
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

@immutable
class LocationState {
  const LocationState({
    required this.status,
    this.position,
    this.errorMessage,
  });

  final LocationStatus status;
  final LatLng? position;
  final String? errorMessage;

  bool get hasPosition => position != null;
  bool get isLoading => status == LocationStatus.requesting;
  bool get isReady => status == LocationStatus.granted && position != null;

  static const LocationState initial = LocationState(
    status: LocationStatus.initial,
  );

  LocationState copyWith({
    LocationStatus? status,
    LatLng? position,
    String? errorMessage,
  }) {
    return LocationState(
      status: status ?? this.status,
      position: position ?? this.position,
      errorMessage: errorMessage,
    );
  }
}
