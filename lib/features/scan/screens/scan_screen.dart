import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../catalog/screens/catalog_screen.dart';

/// Riverpod provider for the scan cart running total.
final scanCartTotalProvider = StateProvider<double>((ref) => 0.0);
final scanCartItemsProvider =
    StateProvider<List<Map<String, dynamic>>>((ref) => []);

class ScanScreen extends ConsumerStatefulWidget {
  final String storeId;
  const ScanScreen({super.key, required this.storeId});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  MobileScannerController? _scannerController;
  bool _isProcessing = false;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;
    if (capture.barcodes.isEmpty) return;

    final barcode = capture.barcodes.first.rawValue;
    if (barcode == null || barcode.isEmpty) return;

    setState(() => _isProcessing = true);

    // Haptic feedback
    HapticFeedback.mediumImpact();

    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get(
        '${AppConstants.products}/barcode/$barcode',
        queryParameters: {'storeId': widget.storeId},
      );

      final product =
          ProductModel.fromJson(response.data['product'] ?? response.data);

      if (!mounted) return;

      _showProductSheet(product);
    } on DioException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product not found')),
        );
        setState(() => _isProcessing = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showProductSheet(ProductModel product) {
    final storeTheme = ref.read(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppConstants.lightBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusSheet),
        ),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppConstants.lightBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                // Product thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: product.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            width: 64,
                            height: 64,
                            color: AppConstants.lightSurface,
                            child: const Icon(Icons.image_outlined),
                          ),
                        )
                      : Container(
                          width: 64,
                          height: 64,
                          color: AppConstants.lightSurface,
                          child: const Icon(Icons.image_outlined),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.lightTextPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Formatters.price(product.price),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  _addToScanCart(product);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Add to Cart'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusSmall),
                  ),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    ).whenComplete(() {
      setState(() => _isProcessing = false);
    });
  }

  void _addToScanCart(ProductModel product) {
    final box = Hive.box('scan_cart');
    final key = '${widget.storeId}_${product.id}';
    final existing = box.get(key);

    if (existing != null) {
      final current = Map<String, dynamic>.from(existing);
      current['quantity'] = (current['quantity'] as int) + 1;
      box.put(key, current);
    } else {
      box.put(key, {
        'productId': product.id,
        'storeId': widget.storeId,
        'name': product.name,
        'price': product.price,
        'imageUrl': product.imageUrl,
        'quantity': 1,
      });
    }

    // Update running total
    _recalculateTotal();

    HapticFeedback.lightImpact();
  }

  void _recalculateTotal() {
    final box = Hive.box('scan_cart');
    double total = 0;
    final items = <Map<String, dynamic>>[];

    for (final key in box.keys) {
      if (key.toString().startsWith(widget.storeId)) {
        final item = Map<String, dynamic>.from(box.get(key));
        total += (item['price'] as num) * (item['quantity'] as int);
        items.add(item);
      }
    }

    ref.read(scanCartTotalProvider.notifier).state = total;
    ref.read(scanCartItemsProvider.notifier).state = items;
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;
    final runningTotal = ref.watch(scanCartTotalProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera Feed ──────────────────────────────────────────────
          MobileScanner(
            controller: _scannerController!,
            onDetect: _onBarcodeDetected,
          ),

          // ── White Overlay with Scan Box ──────────────────────────────
          CustomPaint(
            painter: _ScanOverlayPainter(primaryColor),
            size: Size.infinite,
          ),

          // ── Top Bar ──────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ControlButton(
                  icon: Icons.arrow_back_ios_new,
                  onTap: () {
                    ref.read(storeThemeProvider.notifier).state = null;
                    context.pop();
                  },
                ),
                // Flash toggle
                _ControlButton(
                  icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                  onTap: () {
                    _scannerController?.toggleTorch();
                    setState(() => _flashOn = !_flashOn);
                  },
                ),
              ],
            ),
          ),

          // ── Scan instruction ─────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).size.height * 0.28,
            left: 0,
            right: 0,
            child: const Text(
              'Point at a barcode to scan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
          ),

          // ── Bottom Running Total Bar ─────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).padding.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppConstants.radiusSheet),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 16,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Running Total',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            color: AppConstants.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.price(runningTotal),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: runningTotal > 0
                          ? () =>
                              context.push('/scan-cart/${widget.storeId}')
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusSmall,
                          ),
                        ),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 24),
                      ),
                      child: const Text(
                        'View Cart',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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

// ── Scan Overlay Painter ───────────────────────────────────────────────────
class _ScanOverlayPainter extends CustomPainter {
  final Color accentColor;
  _ScanOverlayPainter(this.accentColor);

  @override
  void paint(Canvas canvas, Size size) {
    final scanBoxSize = size.width * 0.7;
    final left = (size.width - scanBoxSize) / 2;
    final top = (size.height - scanBoxSize) / 2 - 40;

    // Semi-transparent overlay
    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.5);

    // Top area
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, top), overlayPaint);
    // Bottom area
    canvas.drawRect(
        Rect.fromLTRB(0, top + scanBoxSize, size.width, size.height),
        overlayPaint);
    // Left area
    canvas.drawRect(
        Rect.fromLTRB(0, top, left, top + scanBoxSize), overlayPaint);
    // Right area
    canvas.drawRect(
        Rect.fromLTRB(left + scanBoxSize, top, size.width, top + scanBoxSize),
        overlayPaint);

    // Scan box corners
    final cornerPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLength = 30.0;
    final rect =
        Rect.fromLTWH(left, top, scanBoxSize, scanBoxSize);

    // Top-left corner
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(cornerLength, 0),
        cornerPaint);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, cornerLength),
        cornerPaint);

    // Top-right corner
    canvas.drawLine(rect.topRight,
        rect.topRight + const Offset(-cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.topRight,
        rect.topRight + const Offset(0, cornerLength), cornerPaint);

    // Bottom-left corner
    canvas.drawLine(rect.bottomLeft,
        rect.bottomLeft + const Offset(cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.bottomLeft,
        rect.bottomLeft + const Offset(0, -cornerLength), cornerPaint);

    // Bottom-right corner
    canvas.drawLine(rect.bottomRight,
        rect.bottomRight + const Offset(-cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.bottomRight,
        rect.bottomRight + const Offset(0, -cornerLength), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Control Button ─────────────────────────────────────────────────────────
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}
