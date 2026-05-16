import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/store_theme_provider.dart';
import '../../domain/location_state.dart';
import '../../domain/nearby_store.dart';
import '../providers/nearby_providers.dart';
import '../widgets/nearby_map.dart';
import '../widgets/nearby_search_bar.dart';
import '../widgets/nearby_states.dart';
import '../widgets/permission_view.dart';
import '../widgets/store_card.dart';

class NearbyStoresScreen extends ConsumerStatefulWidget {
  const NearbyStoresScreen({super.key});

  @override
  ConsumerState<NearbyStoresScreen> createState() => _NearbyStoresScreenState();
}

class _NearbyStoresScreenState extends ConsumerState<NearbyStoresScreen>
    with TickerProviderStateMixin {
  late final MapController _mapController;
  late final DraggableScrollableController _sheetController;
  bool _permissionDismissed = false;

  static const double _minSheet = 0.18;
  static const double _midSheet = 0.45;
  static const double _maxSheet = 0.92;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _sheetController = DraggableScrollableController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(locationControllerProvider.notifier).requestLocation();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _onMarkerTap(NearbyStore store) {
    ref.read(selectedStoreIdProvider.notifier).state = store.id;
    _animatedMoveTo(store.latLng, 15);
    _sheetController.animateTo(
      _midSheet,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  void _onCardTap(NearbyStore store) {
    ref.read(selectedStoreIdProvider.notifier).state = store.id;
    _animatedMoveTo(store.latLng, 15);
  }

  void _animatedMoveTo(LatLng dest, double zoom) {
    final start = _mapController.camera.center;
    final startZoom = _mapController.camera.zoom;
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeInOut);

    controller.addListener(() {
      final t = curve.value;
      _mapController.move(
        LatLng(
          _lerp(start.latitude, dest.latitude, t),
          _lerp(start.longitude, dest.longitude, t),
        ),
        _lerp(startZoom, zoom, t),
      );
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        controller.dispose();
      }
    });
    controller.forward();
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  Future<void> _handleRecenter() async {
    final loc = ref.read(locationControllerProvider);
    if (loc.position != null) {
      _animatedMoveTo(loc.position!, 14);
    } else {
      await ref.read(locationControllerProvider.notifier).requestLocation();
      final updated = ref.read(locationControllerProvider);
      if (updated.position != null) _animatedMoveTo(updated.position!, 14);
    }
  }

  Future<void> _handlePermissionPrimary(LocationStatus status) async {
    final service = ref.read(locationServiceProvider);
    final notifier = ref.read(locationControllerProvider.notifier);

    switch (status) {
      case LocationStatus.deniedForever:
        await service.openAppSettings();
        await notifier.requestLocation();
      case LocationStatus.serviceDisabled:
        await service.openLocationSettings();
        await notifier.requestLocation();
      case LocationStatus.denied:
      case LocationStatus.error:
      default:
        await notifier.requestLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    // When location first resolves (or changes), pan the map to the user.
    // FlutterMap's `initialCenter` is captured once, so without this listener
    // the user pin stays off-screen if the map mounted before GPS replied.
    ref.listen<LocationState>(locationControllerProvider, (prev, next) {
      final newPos = next.position;
      if (newPos == null) return;
      if (prev?.position == newPos) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _animatedMoveTo(newPos, 14);
      });
    });

    final location = ref.watch(locationControllerProvider);
    final asyncStores = ref.watch(nearbyStoresAsyncProvider);
    final visibleStores = ref.watch(visibleNearbyStoresProvider);
    final mapStores = ref.watch(mappableStoresProvider);
    final selectedId = ref.watch(selectedStoreIdProvider);

    final hasPermissionIssue = location.status == LocationStatus.denied ||
        location.status == LocationStatus.deniedForever ||
        location.status == LocationStatus.serviceDisabled ||
        location.status == LocationStatus.error;
    // The full overlay only blocks the screen on the *first* denial. After
    // dismissal, the user can still browse all stores; a thin banner replaces
    // it so the request to grant location stays one tap away.
    final showPermissionView = hasPermissionIssue && !_permissionDismissed;
    final showPermissionBanner = hasPermissionIssue && _permissionDismissed;

    return Scaffold(
      backgroundColor: AppConstants.darkBackground,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: NearbyMap(
                controller: _mapController,
                userPosition: location.position,
                stores: mapStores,
                selectedStoreId: selectedId,
                onStoreTap: _onMarkerTap,
              ),
            ),

            // Top scrim for legibility
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppConstants.darkBackground.withValues(alpha: 0.92),
                        AppConstants.darkBackground.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Top bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: NearbySearchBar(
                onBack: context.canPop() ? () => context.pop() : null,
              ).animate().slideY(begin: -0.5, end: 0, duration: 320.ms),
            ),

            // Recenter button
            Positioned(
              right: 16,
              bottom: MediaQuery.of(context).size.height * (_midSheet + 0.02),
              child: _RecenterButton(
                loading: location.isLoading,
                onTap: _handleRecenter,
              ),
            ),

            // Bottom draggable panel
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: _midSheet,
              minChildSize: _minSheet,
              maxChildSize: _maxSheet,
              snap: true,
              snapSizes: const [_minSheet, _midSheet, _maxSheet],
              builder: (context, scrollController) {
                return _SheetBody(
                  scrollController: scrollController,
                  child: _buildSheetContent(
                    asyncStores,
                    visibleStores,
                    selectedId,
                    scrollController,
                  ),
                );
              },
            ),

            // Inline banner — once the full overlay has been dismissed.
            if (showPermissionBanner)
              Positioned(
                left: 16,
                right: 16,
                top: 72,
                child: _PermissionBanner(
                  onTap: () =>
                      setState(() => _permissionDismissed = false),
                ),
              ),

            // Full-screen permission overlay (first time only)
            if (showPermissionView)
              Positioned.fill(
                child: ColoredBox(
                  color: AppConstants.darkBackground.withValues(alpha: 0.96),
                  child: PermissionView(
                    state: location,
                    onPrimary: () => _handlePermissionPrimary(location.status),
                    onSecondary: () {
                      setState(() => _permissionDismissed = true);
                      ref.read(locationControllerProvider.notifier).useFallback();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheetContent(
    AsyncValue<List<NearbyStore>> asyncStores,
    List<NearbyStore> visible,
    String? selectedId,
    ScrollController scrollController,
  ) {
    return asyncStores.when(
      loading: () => Column(
        children: [
          const _SheetHeader(title: 'Loading nearby stores…'),
          const Expanded(child: StoreListShimmer()),
        ],
      ),
      error: (e, _) => Column(
        children: [
          const _SheetHeader(title: 'Stores near you'),
          Expanded(
            child: ErrorStoresView(
              message: e.toString(),
              onRetry: () => ref.invalidate(nearbyStoresAsyncProvider),
            ),
          ),
        ],
      ),
      data: (all) {
        final count = visible.length;
        if (all.isEmpty) {
          return Column(
            children: [
              const _SheetHeader(title: 'Stores near you'),
              Expanded(
                child: EmptyStoresView(
                  onRefresh: () => ref.invalidate(nearbyStoresAsyncProvider),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            _SheetHeader(
              title: count == 1 ? '1 store nearby' : '$count stores nearby',
              subtitle: _subtitle(visible),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const _NoSearchResults()
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.only(bottom: 24, top: 4),
                      physics: const BouncingScrollPhysics(),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final store = visible[index];
                        return StoreCard(
                          store: store,
                          selected: store.id == selectedId,
                          onTap: () => _onCardTap(store),
                          onShop: () {
                            // Set store theme → switches to white context
                            ref.read(storeThemeProvider.notifier).state =
                                StoreTheme(
                              primaryColor: store.color,
                              logoUrl: store.logoUrl,
                              storeName: store.name,
                              storeId: store.id,
                            );
                            context.push('/scan/${store.id}');
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  String? _subtitle(List<NearbyStore> stores) {
    final withDistance =
        stores.where((s) => s.distanceKm != null).toList();
    if (withDistance.isEmpty) return null;
    final closest = withDistance
        .map((s) => s.distanceKm!)
        .reduce((a, b) => math.min(a, b));
    return 'Closest: ${closest.toStringAsFixed(1)} km';
  }
}

// ── UI bits ─────────────────────────────────────────────────────────────────
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.scrollController, required this.child});
  final ScrollController scrollController;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppConstants.darkSurface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: AppConstants.darkCardBorder,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppConstants.darkCardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.darkTextPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppConstants.darkTextSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppConstants.darkAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppConstants.darkAccent.withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded,
                    size: 12, color: AppConstants.darkAccent),
                SizedBox(width: 3),
                Text(
                  'Live',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.darkAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No matches for your search.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            color: AppConstants.darkTextSecondary,
          ),
        ),
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppConstants.darkSurface,
      borderRadius: BorderRadius.circular(12),
      elevation: 6,
      shadowColor: Colors.black,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppConstants.darkAccent.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_off_rounded,
                size: 18,
                color: AppConstants.darkAccent,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Showing all stores. Tap to enable location for accurate distances.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: AppConstants.darkTextPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppConstants.darkTextSecondary,
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: -0.2, end: 0);
  }
}

class _RecenterButton extends StatelessWidget {
  const _RecenterButton({required this.loading, required this.onTap});
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppConstants.darkSurface,
      shape: const CircleBorder(
        side: BorderSide(color: AppConstants.darkCardBorder),
      ),
      elevation: 6,
      shadowColor: Colors.black,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: loading ? null : onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppConstants.darkAccent,
                  ),
                )
              : const Icon(
                  Icons.my_location_rounded,
                  color: AppConstants.darkAccent,
                  size: 22,
                ),
        ),
      ),
    ).animate().scale(duration: 280.ms, curve: Curves.easeOutBack);
  }
}
