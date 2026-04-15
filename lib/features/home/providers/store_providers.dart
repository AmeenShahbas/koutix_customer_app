import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../screens/home_screen.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/constants/app_constants.dart';

/// Store filter type for the home screen list
enum StoreFilterType {
  all('All'),
  subscribed('Subscribed'),
  registered('Registered');

  final String label;
  const StoreFilterType(this.label);
}

/// Provider for the currently selected store filter type
final storeFilterTypeProvider = StateProvider<StoreFilterType>((ref) {
  return StoreFilterType.all;
});

/// ═══════════════════════════════════════════════════════════════════════════════
/// SUBSCRIBED STORES PROVIDER
/// Fetches stores the user has subscribed to (marked as favorites/following)
/// ═══════════════════════════════════════════════════════════════════════════════
final subscribedStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    // NOTE: Backend should support query parameter like:
    // GET /stores/nearby?lat=25.2048&lng=55.2708&radius=20&filter=subscribed
    // Or a dedicated endpoint:
    // GET /stores/subscribed?lat=25.2048&lng=55.2708&radius=20

    final response = await dio.get(
      AppConstants.storesNearby,
      queryParameters: {
        'lat': 25.2048,
        'lng': 55.2708,
        'radius': 20,
        'filter': 'subscribed', // Add this query param to backend
      },
    );

    final list = (response.data['stores'] ?? response.data) as List;
    return list.map((e) => StoreModel.fromJson(e)).toList();
  } catch (e, st) {
    debugPrint('[SubscribedStores] Error: $e\n$st');
    return [];
  }
});

/// ═══════════════════════════════════════════════════════════════════════════════
/// REGISTERED STORES PROVIDER
/// Fetches stores where the user has registered or completed membership
/// ═══════════════════════════════════════════════════════════════════════════════
final registeredStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    // NOTE: Backend should support query parameter like:
    // GET /stores/nearby?lat=25.2048&lng=55.2708&radius=20&filter=registered
    // Or a dedicated endpoint:
    // GET /stores/registered?lat=25.2048&lng=55.2708&radius=20

    final response = await dio.get(
      AppConstants.storesNearby,
      queryParameters: {
        'lat': 25.2048,
        'lng': 55.2708,
        'radius': 20,
        'filter': 'registered', // Add this query param to backend
      },
    );

    final list = (response.data['stores'] ?? response.data) as List;
    return list.map((e) => StoreModel.fromJson(e)).toList();
  } catch (e, st) {
    debugPrint('[RegisteredStores] Error: $e\n$st');
    return [];
  }
});

/// ═══════════════════════════════════════════════════════════════════════════════
/// FILTERED STORES PROVIDER
/// Combines all store data and filters based on selected type
/// ═══════════════════════════════════════════════════════════════════════════════
final filteredStoresProvider = FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final filterType = ref.watch(storeFilterTypeProvider);
  final nearbyAsync = ref.watch(nearbyStoresProvider);
  final subscribedAsync = ref.watch(subscribedStoresProvider);
  final registeredAsync = ref.watch(registeredStoresProvider);

  // Return appropriate list based on filter type
  switch (filterType) {
    case StoreFilterType.all:
      return nearbyAsync.valueOrNull ?? [];

    case StoreFilterType.subscribed:
      return subscribedAsync.valueOrNull ?? [];

    case StoreFilterType.registered:
      return registeredAsync.valueOrNull ?? [];
  }
});

/// ═══════════════════════════════════════════════════════════════════════════════
/// LOADING STATE PROVIDER
/// Tracks if any of the store lists are currently loading
/// ═══════════════════════════════════════════════════════════════════════════════
final storesLoadingProvider = Provider.autoDispose<bool>((ref) {
  final filterType = ref.watch(storeFilterTypeProvider);
  final nearbyAsync = ref.watch(nearbyStoresProvider);
  final subscribedAsync = ref.watch(subscribedStoresProvider);
  final registeredAsync = ref.watch(registeredStoresProvider);

  switch (filterType) {
    case StoreFilterType.all:
      return nearbyAsync.isLoading;
    case StoreFilterType.subscribed:
      return subscribedAsync.isLoading;
    case StoreFilterType.registered:
      return registeredAsync.isLoading;
  }
});

/// ═══════════════════════════════════════════════════════════════════════════════
/// STORE COUNT BY TYPE PROVIDER
/// Returns count of stores in each category (for badge display if needed)
/// ═══════════════════════════════════════════════════════════════════════════════
final storeCountsProvider = FutureProvider.autoDispose<Map<StoreFilterType, int>>((ref) async {
  final nearbyAsync = ref.watch(nearbyStoresProvider);
  final subscribedAsync = ref.watch(subscribedStoresProvider);
  final registeredAsync = ref.watch(registeredStoresProvider);

  return {
    StoreFilterType.all: nearbyAsync.valueOrNull?.length ?? 0,
    StoreFilterType.subscribed: subscribedAsync.valueOrNull?.length ?? 0,
    StoreFilterType.registered: registeredAsync.valueOrNull?.length ?? 0,
  };
});
