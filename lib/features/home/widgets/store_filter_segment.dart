import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/store_providers.dart';

/// Segment control widget for filtering stores (All | Subscribed | Registered)
class StoreFilterSegment extends ConsumerWidget {
  final EdgeInsets padding;

  const StoreFilterSegment({
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(storeFilterTypeProvider);

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title ──────────────────────────────────────────────────────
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

          // ── Segment Buttons ────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: AppConstants.darkSurface,
              borderRadius: BorderRadius.circular(AppConstants.radiusCard),
              border: Border.all(
                color: AppConstants.darkCardBorder,
              ),
            ),
            child: Row(
              children: List.generate(
                StoreFilterType.values.length,
                (index) {
                  final filterType = StoreFilterType.values[index];
                  final isSelected = selectedFilter == filterType;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        ref.read(storeFilterTypeProvider.notifier).state =
                            filterType;
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppConstants.darkAccent
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusCard - 2,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          filterType.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppConstants.darkBackground
                                : AppConstants.darkTextSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
