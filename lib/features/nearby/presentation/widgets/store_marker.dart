import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/nearby_store.dart';

/// Pin-shaped marker showing a circular store logo.
class StoreMarker extends StatelessWidget {
  const StoreMarker({
    super.key,
    required this.store,
    required this.selected,
    required this.onTap,
  });

  final NearbyStore store;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ring = selected ? AppConstants.darkAccent : store.color;
    final scale = selected ? 1.15 : 1.0;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(46, 56),
              painter: _PinPainter(color: ring),
            ),
            Positioned(
              top: 5,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.darkBackground,
                  border: Border.all(color: ring, width: 2),
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: store.logoUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _Fallback(color: ring),
                    errorWidget: (_, __, ___) => _Fallback(color: ring),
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

class _Fallback extends StatelessWidget {
  const _Fallback({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppConstants.darkSurface,
      alignment: Alignment.center,
      child: Icon(Icons.store_rounded, size: 18, color: color),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final fill = Paint()..color = color;

    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(size.width * 0.18, size.height * 0.62)
      ..arcToPoint(
        Offset(size.width * 0.82, size.height * 0.62),
        radius: Radius.circular(size.width * 0.5),
        clockwise: false,
      )
      ..close();

    canvas.drawPath(path.shift(const Offset(0, 2)), shadow);
    canvas.drawPath(path, fill);
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color;
}

/// Round "person" marker for the user's current position.
class UserLocationMarker extends StatefulWidget {
  const UserLocationMarker({super.key});

  @override
  State<UserLocationMarker> createState() => _UserLocationMarkerState();
}

class _UserLocationMarkerState extends State<UserLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        return SizedBox(
          width: 56,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 56 * t,
                height: 56 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.darkAccent.withValues(alpha: 0.25 * (1 - t)),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.darkAccent,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppConstants.darkAccent.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
