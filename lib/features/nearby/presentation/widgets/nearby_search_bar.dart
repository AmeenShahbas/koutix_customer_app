import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../providers/nearby_providers.dart';

class NearbySearchBar extends ConsumerStatefulWidget {
  const NearbySearchBar({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<NearbySearchBar> createState() => _NearbySearchBarState();
}

class _NearbySearchBarState extends ConsumerState<NearbySearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(nearbySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          if (widget.onBack != null) ...[
            _IconCircle(
              icon: Icons.arrow_back_rounded,
              onTap: widget.onBack!,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppConstants.darkSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppConstants.darkCardBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      size: 20, color: AppConstants.darkTextSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: AppConstants.darkTextPrimary,
                      ),
                      cursorColor: AppConstants.darkAccent,
                      decoration: const InputDecoration(
                        hintText: 'Search supermarkets near you',
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: AppConstants.darkTextSecondary,
                        ),
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                      onChanged: (v) =>
                          ref.read(nearbySearchQueryProvider.notifier).state = v,
                    ),
                  ),
                  if (_controller.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _controller.clear();
                        ref.read(nearbySearchQueryProvider.notifier).state = '';
                      },
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppConstants.darkTextSecondary),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppConstants.darkSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppConstants.darkCardBorder),
        ),
        child: Icon(icon, size: 20, color: AppConstants.darkTextPrimary),
      ),
    );
  }
}
