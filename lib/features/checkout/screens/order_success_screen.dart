import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';


import '../../../core/constants/app_constants.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../orders/utils/receipt_generator.dart';

class OrderSuccessScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> orderData;

  const OrderSuccessScreen({super.key, required this.orderData});

  @override
  ConsumerState<OrderSuccessScreen> createState() =>
      _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends ConsumerState<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _enableScreenshotProtection();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animController.forward();

    // Clear the scan cart data for this store
    _clearCart();
  }

  @override
  void dispose() {
    _disableScreenshotProtection();
    _animController.dispose();
    super.dispose();
  }

  void _enableScreenshotProtection() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _disableScreenshotProtection() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _clearCart() {
    final storeId = widget.orderData['storeId'] ?? '';
    for (final boxName in ['scan_cart', 'cart']) {
      final box = Hive.box(boxName);
      for (final key in box.keys.toList()) {
        if (key.toString().startsWith(storeId)) {
          box.delete(key);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;
    final storeName = storeTheme?.storeName ?? widget.orderData['storeName'] ?? '';

    final orderId = widget.orderData['orderId'] ?? widget.orderData['_id'] ?? '';
    final orderNumber = widget.orderData['orderNumber'] ?? '';
    final items = (widget.orderData['items'] as List<dynamic>?) ?? [];
    final subtotal = (widget.orderData['subtotal'] as num?)?.toDouble() ?? 0;
    final vat = (widget.orderData['vat'] as num?)?.toDouble() ??
        Formatters.vatAmount(subtotal);
    final total = (widget.orderData['total'] as num?)?.toDouble() ??
        Formatters.totalWithVat(subtotal);
    
    // Generate the same JSON data for the QR code as the backend would for the receipt
    final receiptQrData = widget.orderData['receiptQrData'] ?? 
        (orderNumber.isNotEmpty 
          ? '{"orderId":"$orderId","orderNumber":"$orderNumber","total":$total}' 
          : orderId);

    final fcmMessage = widget.orderData['message'] ??
        AppConstants.fcmMessages['delivered'] ?? '';

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: _animController,
              curve: Curves.easeOut,
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // ── Success Animation ──────────────────────────────────
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 64,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 20),

                // ── Store Logo ─────────────────────────────────────────
                if (storeName.isNotEmpty)
                  Text(
                    storeName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                const SizedBox(height: 8),

                // ── Payment Confirmed ──────────────────────────────────
                Text(
                  'Payment Confirmed!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                if (fcmMessage.toString().isNotEmpty)
                  Text(
                    fcmMessage.toString(),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppConstants.lightTextSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),

                const SizedBox(height: 24),

                // ── Items List (compact) ───────────────────────────────
                if (items.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppConstants.lightSurface,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusCard),
                      border: Border.all(color: AppConstants.lightBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Items',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...items.map((item) {
                          final i = item is Map ? item : {};
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Text(
                                  '${i['quantity'] ?? 1}x',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    i['name'] ?? '',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: AppConstants.lightTextPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  Formatters.price(
                                    ((i['price'] ?? 0) as num).toDouble() *
                                        ((i['quantity'] ?? 1) as num).toInt(),
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppConstants.lightTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 16),
                        _SuccessPriceRow(label: 'Subtotal', value: subtotal),
                        const SizedBox(height: 4),
                        _SuccessPriceRow(label: 'VAT (5%)', value: vat),
                        const Divider(height: 16),
                        _SuccessPriceRow(
                          label: 'Total',
                          value: total,
                          isBold: true,
                          color: primaryColor,
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                // ── QR Code ────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.lightBackground,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusCard),
                    border: Border.all(color: AppConstants.lightBorder),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Receipt QR Code',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      QrImageView(
                        data: receiptQrData.toString(),
                        size: 160,
                        backgroundColor: Colors.white,
                        eyeStyle: QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: primaryColor,
                        ),
                        dataModuleStyle: QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppConstants.lightTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ── Buttons ────────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadReceipt(primaryColor),
                    icon: const Icon(Icons.download_rounded, size: 20),
                    label: const Text(
                      'Download Receipt',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryColor,
                      side: BorderSide(color: primaryColor),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusSmall),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _goHome,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusSmall),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _downloadReceipt(Color primaryColor) async {
    try {
      final path = await ReceiptGenerator.generateAndSave(
        orderData: widget.orderData,
        primaryColor: primaryColor,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt saved to $path')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to generate receipt')),
        );
      }
    }
  }

  void _goHome() {
    // Reset store theme back to dark context
    ref.read(storeThemeProvider.notifier).state = null;
    context.go('/home');
  }
}

class _SuccessPriceRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final Color? color;

  const _SuccessPriceRow({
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
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: color ?? AppConstants.lightTextSecondary,
          ),
        ),
        Text(
          Formatters.price(value),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: color ?? AppConstants.lightTextPrimary,
          ),
        ),
      ],
    );
  }
}
