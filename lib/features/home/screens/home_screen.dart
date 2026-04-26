import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/utils/formatters.dart';

// ── Models ─────────────────────────────────────────────────────────────────
class StoreModel {
  final String id;
  final String name;
  final String address;
  final String logoUrl;
  final String? coverImageUrl;
  final String primaryColor;
  final double latitude;
  final double longitude;
  final double? distanceMeters;
  final bool isOpen;
  final String? openingHours;
  final bool isPromoted;

  StoreModel({
    required this.id,
    required this.name,
    required this.address,
    required this.logoUrl,
    this.coverImageUrl,
    required this.primaryColor,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
    required this.isOpen,
    this.openingHours,
    this.isPromoted = false,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      logoUrl: json['logoUrl'] ?? json['logo'] ?? '',
      coverImageUrl: json['coverImageUrl'] ?? json['coverImage'],
      primaryColor: json['primaryColor'] ?? '#A9ED42',
      latitude: (json['latitude'] ?? json['lat'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? json['lng'] ?? 0).toDouble(),
      distanceMeters: json['distance']?.toDouble(),
      isOpen: json['isOpen'] ?? true,
      openingHours: json['openingHours'],
      isPromoted: json['isPromoted'] ?? false,
    );
  }

  Color get color {
    try {
      return Color(int.parse(primaryColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppConstants.darkAccent;
    }
  }
}

// ── Providers ──────────────────────────────────────────────────────────────
/// Backend returns `{ success: true, data: [...] }` from /stores/customer.
/// This helper unwraps both that shape and the legacy bare list / `{stores}`.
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

/// Promoted carousel — fetches all active stores and filters `isPromoted`
/// client-side, since the backend exposes a single customer-facing list.
final promotedStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get(AppConstants.storesCustomer);
    return _parseStores(response.data).where((s) => s.isPromoted).toList();
  } catch (_) {
    return [];
  }
});

/// Stores Near You — fetches every active store. The home screen only previews
/// the map; the full nearby experience lives on /nearby.
final nearbyStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get(AppConstants.storesCustomer);
    return _parseStores(response.data);
  } catch (_) {
    return [];
  }
});

// ── Home Screen ────────────────────────────────────────────────────────────
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeController.forward();
    _requestLocationPermission();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _requestLocationPermission() async {
    final status = await Permission.location.request();
    if (status.isDenied) {
      // Location denied — use default coords
    }
  }

  @override
  Widget build(BuildContext context) {
    final promotedAsync = ref.watch(promotedStoresProvider);
    final nearbyAsync = ref.watch(nearbyStoresProvider);

    return Scaffold(
      backgroundColor: AppConstants.darkBackground,
      body: SafeArea(
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _fadeController,
            curve: Curves.easeOut,
          ),
          child: CustomScrollView(
            slivers: [
              // ── App Bar ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      // Koutix logo
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppConstants.darkAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text(
                            'K',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.darkBackground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Koutix',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.darkTextPrimary,
                        ),
                      ),
                      const Spacer(),
                      // Orders button
                      IconButton(
                        onPressed: () => context.push('/orders'),
                        icon: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppConstants.darkTextSecondary,
                        ),
                      ),
                      // Logout button
                      IconButton(
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          if (!context.mounted) return;
                          context.go('/phone');
                        },
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: AppConstants.darkTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Promoted Carousel ──────────────────────────────────────
              SliverToBoxAdapter(
                child: promotedAsync.when(
                  data: (stores) {
                    if (stores.isEmpty) return const SizedBox.shrink();
                    return _PromotedCarousel(stores: stores);
                  },
                  loading: () => _CarouselShimmer(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),

              // ── Map Section ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Stores Near You',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.darkTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      nearbyAsync.when(
                        data: (stores) => _StoreMap(stores: stores),
                        loading: () => _MapShimmer(),
                        error: (_, __) => _MapShimmer(),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Store List ─────────────────────────────────────────────
              nearbyAsync.when(
                data: (stores) {
                  if (stores.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            'No stores found nearby',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              color: AppConstants.darkTextSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _StoreListItem(store: stores[index]),
                        childCount: stores.length,
                      ),
                    ),
                  );
                },
                loading: () => SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => _StoreItemShimmer(),
                      childCount: 5,
                    ),
                  ),
                ),
                error: (_, __) => const SliverToBoxAdapter(
                  child: SizedBox.shrink(),
                ),
              ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Promoted Carousel ──────────────────────────────────────────────────────
class _PromotedCarousel extends StatefulWidget {
  final List<StoreModel> stores;
  const _PromotedCarousel({required this.stores});

  @override
  State<_PromotedCarousel> createState() => _PromotedCarouselState();
}

class _PromotedCarouselState extends State<_PromotedCarousel> {
  late final PageController _pageController;
  Timer? _autoAdvanceTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
    _startAutoAdvance();
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoAdvance() {
    _autoAdvanceTimer = Timer.periodic(AppConstants.carouselAutoAdvance, (_) {
      if (!mounted) return;
      final nextPage = (_currentPage + 1) % widget.stores.length;
      _pageController.animateToPage(
        nextPage,
        duration: AppConstants.animDuration,
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: AppConstants.carouselHeight,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.stores.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) {
              final store = widget.stores[index];
              return GestureDetector(
                onTap: () => context.push('/store/${store.id}'),
                child: AnimatedContainer(
                  duration: AppConstants.animDuration,
                  margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppConstants.darkCardBg,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSheet),
                    border: Border.all(color: AppConstants.darkCardBorder),
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusSheet),
                    child: Stack(
                      children: [
                        // Background gradient
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                store.color.withValues(alpha: 0.15),
                                AppConstants.darkCardBg,
                              ],
                            ),
                          ),
                        ),
                        // Content
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              // Store logo
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: store.color.withValues(alpha: 0.3),
                                    width: 2,
                                  ),
                                ),
                                child: ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: store.logoUrl,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(
                                      color: AppConstants.darkSurface,
                                      child: const Icon(
                                        Icons.store,
                                        color: AppConstants.darkTextSecondary,
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: AppConstants.darkSurface,
                                      child: Icon(
                                        Icons.store,
                                        color: store.color,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Store info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Promoted badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppConstants.darkAccent,
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Promoted',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppConstants.darkBackground,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      store.name,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppConstants.darkTextPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      store.address,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13,
                                        color: AppConstants.darkTextSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: AppConstants.darkTextSecondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Dot indicator
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.stores.length, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: AppConstants.animDuration,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color:
                    isActive ? AppConstants.darkAccent : AppConstants.darkCardBorder,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ── Store Map ──────────────────────────────────────────────────────────────
class _StoreMap extends StatelessWidget {
  final List<StoreModel> stores;
  const _StoreMap({required this.stores});

  @override
  Widget build(BuildContext context) {
    final initialPosition = stores.isNotEmpty
        ? LatLng(stores.first.latitude, stores.first.longitude)
        : const LatLng(25.2048, 55.2708); // Dubai default

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusCard),
      child: SizedBox(
        height: 200,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: initialPosition,
                initialZoom: 12.5,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png',
                  fallbackUrl:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.koutix.customer',
                  maxZoom: 19,
                  retinaMode: true,
                ),
                MarkerLayer(
                  markers: stores
                      .map(
                        (store) => Marker(
                          point:
                              LatLng(store.latitude, store.longitude),
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: store.color,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.store_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusCard,
                  ),
                  onTap: () => context.push('/nearby'),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.darkAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.map_rounded,
                              size: 14,
                              color: AppConstants.darkBackground,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Open map',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppConstants.darkBackground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Store List Item ────────────────────────────────────────────────────────
class _StoreListItem extends StatelessWidget {
  final StoreModel store;
  const _StoreListItem({required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/store/${store.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppConstants.darkCardBg,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          border: Border.all(color: AppConstants.darkCardBorder),
        ),
        child: Row(
          children: [
            // Logo
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: store.color.withValues(alpha: 0.3),
                ),
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: store.logoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppConstants.darkSurface,
                    child: const Icon(Icons.store,
                        size: 20, color: AppConstants.darkTextSecondary),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppConstants.darkSurface,
                    child: Icon(Icons.store, size: 20, color: store.color),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.darkTextPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    store.address,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: AppConstants.darkTextSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Badges
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Distance badge
                if (store.distanceMeters != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppConstants.darkSurface,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      Formatters.distance(store.distanceMeters!),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.darkTextSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                // Open/Closed badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: store.isOpen
                        ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                        : Colors.red.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    store.isOpen ? 'Open' : 'Closed',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: store.isOpen
                          ? const Color(0xFF22C55E)
                          : Colors.redAccent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: AppConstants.darkTextSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shimmer Widgets ────────────────────────────────────────────────────────
class _CarouselShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.darkSurface,
      highlightColor: AppConstants.darkCardBorder,
      child: Container(
        height: AppConstants.carouselHeight,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: AppConstants.darkSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusSheet),
        ),
      ),
    );
  }
}

class _MapShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.darkSurface,
      highlightColor: AppConstants.darkCardBorder,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppConstants.darkSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
        ),
      ),
    );
  }
}

class _StoreItemShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.darkSurface,
      highlightColor: AppConstants.darkCardBorder,
      child: Container(
        height: 76,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppConstants.darkSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
        ),
      ),
    );
  }
}
