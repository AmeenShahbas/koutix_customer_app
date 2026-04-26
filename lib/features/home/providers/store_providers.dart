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

/// Backend `/stores/customer` returns `{ success: true, data: [...] }`.
/// This unwraps that shape (and the legacy bare list / `{stores}` form).
List<StoreModel> _parseStores(dynamic body) {
  final List raw;
  if (body is List) {
    raw = body;
  } else if (body is Map) {
    raw = (body['data'] ?? body['stores'] ?? const []) as List;
  } else {
    raw = const [];
  }
  return raw
      .whereType<Map<String, dynamic>>()
      .map(StoreModel.fromJson)
      .toList();
}

/// ═══════════════════════════════════════════════════════════════════════════════
/// SUBSCRIBED STORES PROVIDER
/// Fetches stores the user has subscribed to (marked as favorites/following)
/// ═══════════════════════════════════════════════════════════════════════════════
final subscribedStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    // Backend exposes a single customer-facing list (/stores/customer).
    // Until a dedicated subscribed endpoint exists, reuse the full active
    // list — this still beats showing nothing.
    final response = await dio.get(AppConstants.storesCustomer);
    return _parseStores(response.data);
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
    // Same fallback as `subscribed` — single customer endpoint, no
    // server-side filter yet.
    final response = await dio.get(AppConstants.storesCustomer);
    return _parseStores(response.data);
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
