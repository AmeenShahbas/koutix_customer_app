import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/constants/app_constants.dart';

class StoreListShimmer extends StatelessWidget {
  const StoreListShimmer({super.key, this.itemCount = 6});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      itemCount: itemCount,
      itemBuilder: (_, __) {
        return Shimmer.fromColors(
          baseColor: AppConstants.darkSurface,
          highlightColor: AppConstants.darkCardBorder,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            height: 80,
            decoration: BoxDecoration(
              color: AppConstants.darkSurface,
              borderRadius: BorderRadius.circular(AppConstants.radiusSheet),
            ),
          ),
        );
      },
    );
  }
}

class EmptyStoresView extends StatelessWidget {
  const EmptyStoresView({super.key, required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.storefront_outlined,
              size: 56,
              color: AppConstants.darkTextSecondary.withValues(alpha: 0.6)),
          const SizedBox(height: 14),
          const Text(
            'No supermarkets nearby',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppConstants.darkTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "We couldn't find any stores in your area. Try expanding the search radius.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppConstants.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded,
                color: AppConstants.darkAccent),
            label: const Text(
              'Refresh',
              style: TextStyle(
                fontFamily: 'Inter',
                color: AppConstants.darkAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: AppConstants.darkAccent.withValues(alpha: 0.6),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ErrorStoresView extends StatelessWidget {
  const ErrorStoresView({
    super.key,
    required this.onRetry,
    this.message,
  });
  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          const Text(
            "Couldn't load stores",
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppConstants.darkTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message ?? 'Please check your internet connection and try again.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppConstants.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(
              'Retry',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.darkAccent,
              foregroundColor: AppConstants.darkBackground,
              padding:
                  const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
