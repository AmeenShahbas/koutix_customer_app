import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationServiceException implements Exception {
  LocationServiceException(this.code, this.message);
  final LocationErrorCode code;
  final String message;
  @override
  String toString() => 'LocationServiceException($code): $message';
}

enum LocationErrorCode {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

/// Wraps `geolocator` with a small, intent-driven API used by Riverpod.
///
/// All methods throw [LocationServiceException] on failure so the calling
/// notifier can map them to a precise [LocationStatus].
class LocationService {
  const LocationService();

  /// Default fallback used when permission is denied (Dubai centre).
  static const LatLng defaultFallback = LatLng(25.2048, 55.2708);

  Future<bool> isServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  Future<LocationPermission> currentPermission() {
    return Geolocator.checkPermission();
  }

  Future<LatLng> getCurrentPosition({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceException(
        LocationErrorCode.serviceDisabled,
        'Location services are turned off. Please enable GPS to find stores near you.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationServiceException(
        LocationErrorCode.permissionDeniedForever,
        'Location permission is permanently denied. Open Settings to grant access.',
      );
    }

    if (permission == LocationPermission.denied) {
      throw LocationServiceException(
        LocationErrorCode.permissionDenied,
        'Location permission was denied. We need it to show stores near you.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(timeout);
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      throw LocationServiceException(
        LocationErrorCode.timeout,
        'Could not determine your location. Please try again.',
      );
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
