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
  bool _flashOn = false;
  String? _lastBarcode;
  DateTime _lastScanAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _recalculateTotal());
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (capture.barcodes.isEmpty) return;
    final raw = capture.barcodes.first.rawValue;
    if (raw == null) return;
    final barcode = raw.trim();
    if (barcode.isEmpty) return;

    // Same-code cooldown so a held barcode doesn't add 30/sec.
    final now = DateTime.now();
    if (barcode == _lastBarcode &&
        now.difference(_lastScanAt) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastBarcode = barcode;
    _lastScanAt = now;

    HapticFeedback.mediumImpact();

    try {
      final dio = ref.read(dioProvider);
      final encoded = Uri.encodeComponent(barcode);
      final response = await dio.get(
        '${AppConstants.storeDetail}/${widget.storeId}/${AppConstants.products}/barcode/$encoded',
      );
      debugPrint('[scan] barcode=$barcode resp=${response.data}');
      final data = response.data is Map
          ? (response.data['data'] ?? response.data['product'] ?? response.data)
          : response.data;
      final product = ProductModel.fromJson(data as Map<String, dynamic>);
      if (!mounted) return;
      _addToScanCart(product);
      _showAddedSnack(product.name);
    } on DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      final msg = status == 404
          ? 'No product matches "$barcode"'
          : 'Lookup failed (${status ?? 'no response'})';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg),
            duration: const Duration(milliseconds: 1500),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (_) {}
  }

  void _showAddedSnack(String name) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added $name'),
          duration: const Duration(milliseconds: 900),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
    _recalculateTotal();
    HapticFeedback.lightImpact();
  }

  void _updateQuantity(String key, int newQuantity) {
    final box = Hive.box('scan_cart');
    if (newQuantity <= 0) {
      box.delete(key);
    } else {
      final item = Map<String, dynamic>.from(box.get(key));
      item['quantity'] = newQuantity;
      box.put(key, item);
    }
    _recalculateTotal();
  }

  void _removeItem(String key) {
    Hive.box('scan_cart').delete(key);
    _recalculateTotal();
  }

  void _recalculateTotal() {
    final box = Hive.box('scan_cart');
    double total = 0;
    final items = <Map<String, dynamic>>[];

    for (final key in box.keys) {
      if (key.toString().startsWith(widget.storeId)) {
        final item = Map<String, dynamic>.from(box.get(key));
        item['_key'] = key.toString();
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
    final items = ref.watch(scanCartItemsProvider);
    final subtotal = ref.watch(scanCartTotalProvider);
    final vat = Formatters.vatAmount(subtotal);
    final total = Formatters.totalWithVat(subtotal);
    final cameraHeight = MediaQuery.of(context).size.height * 0.38;

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Camera Viewport ────────────────────────────────────────
            SizedBox(
              height: cameraHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(AppConstants.radiusSheet),
                      ),
                      child: MobileScanner(
                        controller: _scannerController!,
                        onDetect: _onBarcodeDetected,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ScanOverlayPainter(primaryColor),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 12,
                    right: 12,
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
                  const Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: Text(
                      'Point at a barcode to scan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Scanned Items List ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Text(
                    'Scanned Items',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppConstants.lightTextPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (items.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        final box = Hive.box('scan_cart');
                        for (final key in box.keys.toList()) {
                          if (key.toString().startsWith(widget.storeId)) {
                            box.delete(key);
                          }
                        }
                        _recalculateTotal();
                      },
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_scanner,
                            size: 56,
                            color: AppConstants.lightBorder,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No items yet',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Scan a barcode to add it here',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppConstants.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final key = item['_key'] as String;
                        return Dismissible(
                          key: Key(key),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _removeItem(key),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusCard,
                              ),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppConstants.lightBackground,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusCard,
                              ),
                              border: Border.all(
                                color: AppConstants.lightBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: item['imageUrl'] != null
                                      ? CachedNetworkImage(
                                          imageUrl: item['imageUrl'],
                                          width: 52,
                                          height: 52,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) =>
                                              _imagePlaceholder(),
                                        )
                                      : _imagePlaceholder(),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['name'] ?? '',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              AppConstants.lightTextPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        Formatters.price(
                                          (item['price'] as num).toDouble(),
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _SmallStepperBtn(
                                      icon: Icons.remove,
                                      color: primaryColor,
                                      onTap: () => _updateQuantity(
                                        key,
                                        (item['quantity'] as int) - 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      child: Text(
                                        '${item['quantity']}',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppConstants.lightTextPrimary,
                                        ),
                                      ),
                                    ),
                                    _SmallStepperBtn(
                                      icon: Icons.add,
                                      color: primaryColor,
                                      onTap: () => _updateQuantity(
                                        key,
                                        (item['quantity'] as int) + 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // ── Totals + Generate Bill ─────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              decoration: const BoxDecoration(
                color: AppConstants.lightBackground,
                border: Border(
                  top: BorderSide(color: AppConstants.lightBorder),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    _PriceRow(label: 'Subtotal', value: subtotal),
                    const SizedBox(height: 6),
                    _PriceRow(label: 'VAT (5%)', value: vat),
                    const Divider(height: 20),
                    _PriceRow(
                      label: 'Total',
                      value: total,
                      isBold: true,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: items.isEmpty
                            ? null
                            : () => context.push(
                                  '/checkout/${widget.storeId}?type=scan',
                                ),
                        icon: const Icon(Icons.receipt_long, size: 20),
                        label: const Text(
                          'Generate Bill',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppConstants.lightBorder,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusSmall,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        width: 52,
        height: 52,
        color: AppConstants.lightSurface,
        child: const Icon(Icons.image_outlined, size: 22),
      );
}

class _ScanOverlayPainter extends CustomPainter {
  final Color accentColor;
  _ScanOverlayPainter(this.accentColor);

  @override
  void paint(Canvas canvas, Size size) {
    final scanBoxSize = size.width * 0.55;
    final left = (size.width - scanBoxSize) / 2;
    final top = (size.height - scanBoxSize) / 2 - 10;

    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.45);
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, top), overlayPaint);
    canvas.drawRect(
      Rect.fromLTRB(0, top + scanBoxSize, size.width, size.height),
      overlayPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, top, left, top + scanBoxSize),
      overlayPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(left + scanBoxSize, top, size.width, top + scanBoxSize),
      overlayPaint,
    );

    final cornerPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLength = 24.0;
    final rect = Rect.fromLTWH(left, top, scanBoxSize, scanBoxSize);

    canvas.drawLine(rect.topLeft,
        rect.topLeft + const Offset(cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.topLeft,
        rect.topLeft + const Offset(0, cornerLength), cornerPaint);
    canvas.drawLine(rect.topRight,
        rect.topRight + const Offset(-cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.topRight,
        rect.topRight + const Offset(0, cornerLength), cornerPaint);
    canvas.drawLine(rect.bottomLeft,
        rect.bottomLeft + const Offset(cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.bottomLeft,
        rect.bottomLeft + const Offset(0, -cornerLength), cornerPaint);
    canvas.drawLine(rect.bottomRight,
        rect.bottomRight + const Offset(-cornerLength, 0), cornerPaint);
    canvas.drawLine(rect.bottomRight,
        rect.bottomRight + const Offset(0, -cornerLength), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final Color? color;

  const _PriceRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: color ?? AppConstants.lightTextSecondary,
          ),
        ),
        Text(
          Formatters.price(value),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: color ?? AppConstants.lightTextPrimary,
          ),
        ),
      ],
    );
  }
}

class _SmallStepperBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SmallStepperBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
    );
  }
}
