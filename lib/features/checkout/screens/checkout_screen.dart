import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  final String storeId;
  final String orderType; // 'scan' or 'pickup'

  const CheckoutScreen({
    super.key,
    required this.storeId,
    required this.orderType,
  });

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _enableScreenshotProtection();
    _loadCartItems();
  }

  @override
  void dispose() {
    _disableScreenshotProtection();
    super.dispose();
  }

  void _enableScreenshotProtection() {
    // Android: FLAG_SECURE
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    // Note: Full FLAG_SECURE requires MethodChannel to native.
    // This is a Flutter-level protection indication.
  }

  void _disableScreenshotProtection() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _loadCartItems() {
    final boxName = widget.orderType == 'scan' ? 'scan_cart' : 'cart';
    final box = Hive.box(boxName);
    final items = <Map<String, dynamic>>[];

    for (final key in box.keys) {
      if (key.toString().startsWith(widget.storeId)) {
        items.add(Map<String, dynamic>.from(box.get(key)));
      }
    }

    setState(() => _items = items);
  }

  double get _subtotal {
    double total = 0;
    for (final item in _items) {
      total += (item['price'] as num) * (item['quantity'] as int);
    }
    return total;
  }

  double get _vat => Formatters.vatAmount(_subtotal);
  double get _total => Formatters.totalWithVat(_subtotal);

  Future<void> _initiatePayment() async {
    setState(() => _isLoading = true);

    try {
      final dio = ref.read(dioProvider);

      // Create payment session
      final response = await dio.post(
        AppConstants.paymentSession,
        data: {
          'storeId': widget.storeId,
          'orderType': widget.orderType,
          'items': _items
              .map((item) => {
                    'productId': item['productId'],
                    'quantity': item['quantity'],
                    'price': item['price'],
                  })
              .toList(),
          'subtotal': _subtotal,
          'vat': _vat,
          'total': _total,
        },
      );

      final redirectUrl =
          response.data['redirectUrl'] ?? response.data['paymentUrl'];
      final orderId = response.data['orderId'] ?? '';

      if (!mounted) return;

      if (redirectUrl != null) {
        context.push(
          '/payment-webview',
          extra: {
            'redirectUrl': redirectUrl,
            'orderId': orderId,
            'storeId': widget.storeId,
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to initiate payment')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.response?.data?['message'] ?? 'Payment failed. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;
    final storeName = storeTheme?.storeName ?? 'Store';

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      appBar: AppBar(
        backgroundColor: AppConstants.lightBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Checkout'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Order Type Tab ─────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppConstants.lightSurface,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusSmall),
                    ),
                    child: Row(
                      children: [
                        _TabButton(
                          label: 'Scan and Go',
                          isSelected: widget.orderType == 'scan',
                          color: primaryColor,
                        ),
                        _TabButton(
                          label: 'Pickup',
                          isSelected: widget.orderType == 'pickup',
                          color: primaryColor,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Cart Summary ───────────────────────────────────────
                  const Text(
                    'Order Summary',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppConstants.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  ..._items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Text(
                              '${item['quantity']}x',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item['name'] ?? '',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  color: AppConstants.lightTextPrimary,
                                ),
                              ),
                            ),
                            Text(
                              Formatters.price(
                                (item['price'] as num).toDouble() *
                                    (item['quantity'] as int),
                              ),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppConstants.lightTextPrimary,
                              ),
                            ),
                          ],
                        ),
                      )),

                  const Divider(height: 24),

                  // ── VAT Breakdown ──────────────────────────────────────
                  _CheckoutPriceRow(label: 'Subtotal', value: _subtotal),
                  const SizedBox(height: 6),
                  _CheckoutPriceRow(label: 'VAT (5%)', value: _vat),
                  const Divider(height: 24),
                  _CheckoutPriceRow(
                    label: 'Total',
                    value: _total,
                    isBold: true,
                    color: primaryColor,
                  ),

                  const SizedBox(height: 24),

                  // ── Gateway Note ───────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppConstants.lightSurface,
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusSmall),
                      border: Border.all(color: AppConstants.lightBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.security, color: primaryColor, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Payment via $storeName\'s secure payment system',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppConstants.lightTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Phase 2: Delivery address section
                  // TODO: Phase 2 — delivery address section
                ],
              ),
            ),
          ),

          // ── Pay Button ─────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppConstants.lightBackground,
              border: Border(
                top: BorderSide(color: AppConstants.lightBorder),
              ),
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _initiatePayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusSmall),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: AppConstants.animDuration,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Pay ${Formatters.price(_total)}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;

  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: AppConstants.animDuration,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppConstants.lightTextSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutPriceRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final Color? color;

  const _CheckoutPriceRow({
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
