import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';

class ScanCartScreen extends ConsumerStatefulWidget {
  final String storeId;
  const ScanCartScreen({super.key, required this.storeId});

  @override
  ConsumerState<ScanCartScreen> createState() => _ScanCartScreenState();
}

class _ScanCartScreenState extends ConsumerState<ScanCartScreen> {
  List<MapEntry<String, Map<String, dynamic>>> _items = [];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() {
    final box = Hive.box('scan_cart');
    final items = <MapEntry<String, Map<String, dynamic>>>[];

    for (final key in box.keys) {
      if (key.toString().startsWith(widget.storeId)) {
        items.add(MapEntry(
          key.toString(),
          Map<String, dynamic>.from(box.get(key)),
        ));
      }
    }

    setState(() => _items = items);
  }

  double get _subtotal {
    double total = 0;
    for (final item in _items) {
      total += (item.value['price'] as num) * (item.value['quantity'] as int);
    }
    return total;
  }

  double get _vat => Formatters.vatAmount(_subtotal);
  double get _total => Formatters.totalWithVat(_subtotal);

  void _updateQuantity(String key, int newQuantity) {
    final box = Hive.box('scan_cart');
    if (newQuantity <= 0) {
      box.delete(key);
    } else {
      final item = Map<String, dynamic>.from(box.get(key));
      item['quantity'] = newQuantity;
      box.put(key, item);
    }
    _loadItems();
  }

  void _removeItem(String key) {
    final box = Hive.box('scan_cart');
    box.delete(key);
    _loadItems();
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;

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
        title: const Text('Your Cart'),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: () {
                final box = Hive.box('scan_cart');
                for (final key in box.keys.toList()) {
                  if (key.toString().startsWith(widget.storeId)) {
                    box.delete(key);
                  }
                }
                _loadItems();
              },
              child: Text(
                'Clear',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                  color: Colors.redAccent,
                ),
              ),
            ),
        ],
      ),
      body: _items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: AppConstants.lightBorder,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Scan products to add them here',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // ── Item List ──────────────────────────────────────────
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final entry = _items[index];
                      final item = entry.value;
                      final key = entry.key;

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
                              // Thumbnail
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: item['imageUrl'] != null
                                    ? CachedNetworkImage(
                                        imageUrl: item['imageUrl'],
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>
                                            Container(
                                          width: 56,
                                          height: 56,
                                          color: AppConstants.lightSurface,
                                          child: const Icon(
                                            Icons.image_outlined,
                                            size: 24,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        width: 56,
                                        height: 56,
                                        color: AppConstants.lightSurface,
                                        child: const Icon(
                                          Icons.image_outlined,
                                          size: 24,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              // Name + Price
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
                                        color: AppConstants.lightTextPrimary,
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
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Quantity controls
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
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      '${item['quantity']}',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppConstants.lightTextPrimary,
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

                // ── VAT Breakdown + Pay Button ─────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: AppConstants.lightBackground,
                    border: Border(
                      top: BorderSide(color: AppConstants.lightBorder),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        _PriceRow(label: 'Subtotal', value: _subtotal),
                        const SizedBox(height: 6),
                        _PriceRow(label: 'VAT (5%)', value: _vat),
                        const Divider(height: 20),
                        _PriceRow(
                          label: 'Total',
                          value: _total,
                          isBold: true,
                          color: primaryColor,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () => context.push(
                              '/checkout/${widget.storeId}?type=scan',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusSmall,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Proceed to Payment',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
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
