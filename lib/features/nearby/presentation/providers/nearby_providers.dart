import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/providers/app_providers.dart';
import '../../data/location_service.dart';
import '../../data/nearby_repository.dart';
import '../../domain/location_state.dart';
import '../../domain/nearby_store.dart';

/// ── Singletons ──────────────────────────────────────────────────────────────
final locationServiceProvider = Provider<LocationService>((ref) {
  return const LocationService();
});

final nearbyRepositoryProvider = Provider<NearbyRepository>((ref) {
  return NearbyRepository(ref.watch(dioProvider));
});

/// ── Live user location ──────────────────────────────────────────────────────
class LocationController extends StateNotifier<LocationState> {
  LocationController(this._service) : super(LocationState.initial);

  final LocationService _service;

  Future<void> requestLocation() async {
    if (state.isLoading) return;
    state = state.copyWith(status: LocationStatus.requesting);

    try {
      final position = await _service.getCurrentPosition();
      state = LocationState(
        status: LocationStatus.granted,
        position: position,
      );
    } on LocationServiceException catch (e) {
      state = LocationState(
        status: switch (e.code) {
          LocationErrorCode.serviceDisabled => LocationStatus.serviceDisabled,
          LocationErrorCode.permissionDenied => LocationStatus.denied,
          LocationErrorCode.permissionDeniedForever =>
            LocationStatus.deniedForever,
          LocationErrorCode.timeout => LocationStatus.error,
          LocationErrorCode.unknown => LocationStatus.error,
        },
        position: state.position,
        errorMessage: e.message,
      );
    } catch (e) {
      state = LocationState(
        status: LocationStatus.error,
        position: state.position,
        errorMessage: e.toString(),
      );
    }
  }

  /// Used when the user opts to continue without location — falls back to
  /// the default centre so nearby stores can still load.
  void useFallback() {
    state = const LocationState(
      status: LocationStatus.granted,
      position: LocationService.defaultFallback,
    );
  }
}

final locationControllerProvider =
    StateNotifierProvider<LocationController, LocationState>((ref) {
  return LocationController(ref.watch(locationServiceProvider));
});

/// ── All stores (with distance from user when available) ───────────────────
///
/// Calls `GET /stores/customer` which returns every store added to the system
/// (except suspended/rejected ones). The repository augments results with
/// `distanceKm` once GPS is available; the provider rebuilds when location
/// changes so distances refresh automatically.
final nearbyStoresAsyncProvider =
    FutureProvider.autoDispose<List<NearbyStore>>((ref) async {
  final location = ref.watch(locationControllerProvider);
  final LatLng? center = location.position;

  final repo = ref.watch(nearbyRepositoryProvider);
  final cancelToken = ref.cacheFor(const Duration(minutes: 2));

  return repo.fetchAll(center: center, cancelToken: cancelToken);
});

/// Subset of all stores that have valid coordinates — used by the map layer
/// so we don't drop pins at (0,0) when a backend record is missing geo data.
final mappableStoresProvider =
    Provider.autoDispose<List<NearbyStore>>((ref) {
  final all = ref.watch(nearbyStoresAsyncProvider).valueOrNull ??
      const <NearbyStore>[];
  return [
    for (final s in all)
      if (s.latitude != 0 || s.longitude != 0) s,
  ];
});

/// Tracks the currently selected store (tap-on-card / tap-on-marker).
final selectedStoreIdProvider = StateProvider<String?>((ref) => null);

/// Search query for the top bar.
final nearbySearchQueryProvider = StateProvider<String>((ref) => '');

/// Filtered + sorted store list for the bottom panel.
final visibleNearbyStoresProvider =
    Provider.autoDispose<List<NearbyStore>>((ref) {
  final asyncStores = ref.watch(nearbyStoresAsyncProvider);
  final query = ref.watch(nearbySearchQueryProvider).trim().toLowerCase();
  final all = asyncStores.valueOrNull ?? const <NearbyStore>[];

  // Always materialise a *growable* list — `valueOrNull` can return a
  // const/unmodifiable list while the future is loading, and `.sort()` on an
  // unmodifiable list throws "Unsupported operation: sort".
  final filtered = <NearbyStore>[
    if (query.isEmpty)
      ...all
    else
      ...all.where((s) =>
          s.name.toLowerCase().contains(query) ||
          s.address.toLowerCase().contains(query)),
  ];

  if (filtered.length > 1) {
    filtered.sort((a, b) {
      final da = a.distanceKm ?? double.infinity;
      final db = b.distanceKm ?? double.infinity;
      return da.compareTo(db);
    });
  }
  return filtered;
});

/// Helper: cancel pending Dio request on dispose, while keeping result alive
/// briefly across rebuilds.
extension _CacheFor on Ref<Object?> {
  CancelToken cacheFor(Duration duration) {
    final token = CancelToken();
    final timer = Future.delayed(duration);
    onDispose(() {
      token.cancel('Provider disposed');
      timer.ignore();
    });
    return token;
  }
}
