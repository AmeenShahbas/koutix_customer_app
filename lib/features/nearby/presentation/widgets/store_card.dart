import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/nearby_store.dart';

class StoreCard extends StatelessWidget {
  const StoreCard({
    super.key,
    required this.store,
    required this.selected,
    required this.onTap,
    required this.onShop,
  });

  final NearbyStore store;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppConstants.darkAccent : store.color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppConstants.darkCardBg,
        borderRadius: BorderRadius.circular(AppConstants.radiusSheet),
        border: Border.all(
          color: selected
              ? AppConstants.darkAccent.withValues(alpha: 0.6)
              : AppConstants.darkCardBorder,
          width: selected ? 1.5 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppConstants.darkAccent.withValues(alpha: 0.18),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.radiusSheet),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _Logo(store: store, accent: accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppConstants.darkTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (store.distanceKm != null) ...[
                            const Icon(
                              Icons.near_me_rounded,
                              size: 12,
                              color: AppConstants.darkTextSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${store.distanceKm!.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: AppConstants.darkTextSecondary,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          _StatusBadge(isOpen: store.isOpen),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _ShopButton(onTap: onShop, accent: accent),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.05, end: 0);
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.store, required this.accent});
  final NearbyStore store;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
      ),
      child: ClipOval(
        child: CachedNetworkImage(
          imageUrl: store.logoUrl,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            color: AppConstants.darkSurface,
            child: Icon(Icons.store_rounded,
                size: 22, color: AppConstants.darkTextSecondary),
          ),
          errorWidget: (_, __, ___) => Container(
            color: AppConstants.darkSurface,
            alignment: Alignment.center,
            child: Icon(Icons.store_rounded, size: 22, color: accent),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isOpen});
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final color = isOpen ? const Color(0xFF22C55E) : Colors.redAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 5),
          Text(
            isOpen ? 'Open' : 'Closed',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopButton extends StatelessWidget {
  const _ShopButton({required this.onTap, required this.accent});
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppConstants.darkAccent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: AppConstants.darkAccent.withValues(alpha: 0.35),
              blurRadius: 10,
              spreadRadius: -2,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Shop In Store',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppConstants.darkBackground,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.arrow_forward_rounded,
                size: 14, color: AppConstants.darkBackground),
          ],
        ),
      ),
    );
  }
}
