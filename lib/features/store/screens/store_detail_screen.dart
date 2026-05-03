import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../home/screens/home_screen.dart';

// ── Store Detail Provider ──────────────────────────────────────────────────
final storeDetailProvider =
    FutureProvider.autoDispose.family<StoreModel, String>((ref, storeId) async {
  final dio = ref.watch(dioProvider);
  final response = await dio.get('${AppConstants.storeDetail}/$storeId');
  return StoreModel.fromJson(response.data['store'] ?? response.data);
});

class StoreDetailScreen extends ConsumerWidget {
  final String storeId;
  const StoreDetailScreen({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeAsync = ref.watch(storeDetailProvider(storeId));

    return Scaffold(
      backgroundColor: AppConstants.darkBackground,
      body: storeAsync.when(
        data: (store) => _StoreDetailContent(storeId: storeId, store: store),
        loading: () => _StoreDetailShimmer(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Failed to load store',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  color: AppConstants.darkTextPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(storeDetailProvider(storeId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreDetailContent extends ConsumerWidget {
  final String storeId;
  final StoreModel store;
  const _StoreDetailContent({required this.storeId, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      slivers: [
        // ── Cover Image with Gradient ──────────────────────────────────
        SliverToBoxAdapter(
          child: Stack(
            children: [
              // Cover image
              SizedBox(
                height: 260,
                width: double.infinity,
                child: store.coverImageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: store.coverImageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: AppConstants.darkSurface,
                        ),
                        errorWidget: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                store.color.withValues(alpha: 0.3),
                                AppConstants.darkBackground,
                              ],
                            ),
                          ),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              store.color.withValues(alpha: 0.4),
                              AppConstants.darkBackground,
                            ],
                          ),
                        ),
                      ),
              ),
              // Gradient overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppConstants.darkBackground.withValues(alpha: 0.6),
                        AppConstants.darkBackground,
                      ],
                      stops: const [0.3, 0.7, 1.0],
                    ),
                  ),
                ),
              ),
              // Back button
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                child: GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppConstants.darkBackground.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Store Info ─────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo + Name
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: store.color.withValues(alpha: 0.5),
                          width: 2.5,
                        ),
                      ),
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: store.logoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppConstants.darkSurface,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: AppConstants.darkSurface,
                            child: Icon(Icons.store, color: store.color),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.name,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.darkTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: store.isOpen
                                      ? const Color(0xFF22C55E)
                                      : Colors.redAccent,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                store.isOpen ? 'Open Now' : 'Closed',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: store.isOpen
                                      ? const Color(0xFF22C55E)
                                      : Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Address
                Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: AppConstants.darkTextSecondary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        store.address,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: AppConstants.darkTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (store.openingHours != null)
                  Row(
                    children: [
                      Icon(Icons.access_time,
                          color: AppConstants.darkTextSecondary, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        store.openingHours!,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: AppConstants.darkTextSecondary,
                        ),
                      ),
                    ],
                  ),
                if (store.distanceMeters != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.directions_walk,
                          color: AppConstants.darkTextSecondary, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.distance(store.distanceMeters!),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: AppConstants.darkTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 32),

                // ── Action Buttons ─────────────────────────────────────
                _ActionButton(
                  label: 'Shop In Store',
                  subtitle: 'Scan products & checkout',
                  icon: Icons.qr_code_scanner_rounded,
                  color: store.color,
                  onTap: () => _enterStore(context, ref, 'scan'),
                ),
                const SizedBox(height: 12),
                _ActionButton(
                  label: 'Pickup Order',
                  subtitle: 'Order ahead & collect',
                  icon: Icons.shopping_bag_outlined,
                  color: store.color,
                  onTap: () => _enterStore(context, ref, 'pickup'),
                ),
                const SizedBox(height: 12),
                // Phase 2 placeholder
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.darkSurface,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusCard),
                    border: Border.all(color: AppConstants.darkCardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppConstants.darkCardBorder,
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusSmall),
                        ),
                        child: const Icon(
                          Icons.local_shipping_outlined,
                          color: AppConstants.darkTextSecondary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Order Delivery',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppConstants.darkTextSecondary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Coming in Phase 2',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: AppConstants.darkTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.darkCardBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Soon',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.darkTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _enterStore(BuildContext context, WidgetRef ref, String mode) {
    // Set store theme → switches to white context
    ref.read(storeThemeProvider.notifier).state = StoreTheme(
      primaryColor: store.color,
      logoUrl: store.logoUrl,
      storeName: store.name,
      storeId: store.id,
    );

    if (mode == 'scan') {
      context.pushNamed('scan', pathParameters: {'storeId': storeId});
    } else {
      context.pushNamed('catalog', pathParameters: {'storeId': storeId});
    }
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animDuration,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppConstants.darkSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.darkTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppConstants.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}

class _StoreDetailShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.darkSurface,
      highlightColor: AppConstants.darkCardBorder,
      child: Column(
        children: [
          Container(height: 260, color: AppConstants.darkSurface),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppConstants.darkSurface,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 20,
                            width: 150,
                            color: AppConstants.darkSurface,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 14,
                            width: 80,
                            color: AppConstants.darkSurface,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
