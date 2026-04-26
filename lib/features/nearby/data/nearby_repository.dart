import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/nearby_store.dart';

class NearbyRepository {
  NearbyRepository(this._dio);

  final Dio _dio;

  /// Fetches **all active stores** from `GET /stores/customer`.
  ///
  /// This is the primary listing endpoint for the customer app. Distance to
  /// the user is computed client-side once a location is available.
  ///
  /// If [center] is provided, results are augmented with `distanceKm` and
  /// returned sorted nearest-first.
  Future<List<NearbyStore>> fetchAll({
    LatLng? center,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      AppConstants.storesCustomer,
      cancelToken: cancelToken,
    );

    final raw = _extractList(response.data);
    final stores = raw
        .whereType<Map<String, dynamic>>()
        .map(NearbyStore.fromJson)
        .where((s) => s.id.isNotEmpty)
        .toList();

    if (center == null) return stores;

    const distance = Distance();
    final withDistance = stores.map((s) {
      final km = distance.as(LengthUnit.Kilometer, center, s.latLng);
      return s.copyWith(distanceKm: km);
    }).toList()
      ..sort((a, b) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        return da.compareTo(db);
      });
    return withDistance;
  }

  /// Fetches stores from `GET /stores/nearby?lat&lng&radius` — kept for
  /// callers that need server-side radius filtering.
  Future<List<NearbyStore>> fetchNearby({
    required LatLng center,
    double radiusKm = AppConstants.nearbyRadiusKm,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<dynamic>(
      AppConstants.storesNearby,
      queryParameters: {
        'lat': center.latitude,
        'lng': center.longitude,
        'radius': radiusKm,
      },
      cancelToken: cancelToken,
    );

    return _extractList(response.data)
        .whereType<Map<String, dynamic>>()
        .map(NearbyStore.fromJson)
        .where((s) => s.id.isNotEmpty)
        .toList();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      return (data['data'] ?? data['stores'] ?? const []) as List<dynamic>;
    }
    return const [];
  }
}
