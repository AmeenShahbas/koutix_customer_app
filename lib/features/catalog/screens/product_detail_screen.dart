import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';
import 'catalog_screen.dart';

// ── Product Detail Provider ────────────────────────────────────────────────
final productDetailProvider = FutureProvider.autoDispose
    .family<ProductModel, Map<String, String>>((ref, params) async {
  final dio = ref.watch(dioProvider);
  final storeId = params['storeId']!;
  final productId = params['productId']!;
  final response =
      await dio.get('${AppConstants.products}/$productId?storeId=$storeId');
  return ProductModel.fromJson(response.data['product'] ?? response.data);
});

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String storeId;
  final String productId;

  const ProductDetailScreen({
    super.key,
    required this.storeId,
    required this.productId,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;

  void _addToCart(ProductModel product) {
    final box = Hive.box('cart');
    final key = '${widget.storeId}_${product.id}';
    final existing = box.get(key);

    if (existing != null) {
      final current = Map<String, dynamic>.from(existing);
      current['quantity'] = (current['quantity'] as int) + _quantity;
      box.put(key, current);
    } else {
      box.put(key, {
        'productId': product.id,
        'storeId': widget.storeId,
        'name': product.name,
        'price': product.price,
        'imageUrl': product.imageUrl,
        'quantity': _quantity,
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} added to cart'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;
    final productAsync = ref.watch(productDetailProvider({
      'storeId': widget.storeId,
      'productId': widget.productId,
    }));

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      appBar: AppBar(
        backgroundColor: AppConstants.lightBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Product Details'),
      ),
      body: productAsync.when(
        data: (product) => _ProductDetailBody(
          product: product,
          primaryColor: primaryColor,
          quantity: _quantity,
          onQuantityChanged: (q) => setState(() => _quantity = q),
          onAddToCart: () => _addToCart(product),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (e, _) => Center(
          child: Text('Failed to load product: $e'),
        ),
      ),
    );
  }
}

class _ProductDetailBody extends StatelessWidget {
  final ProductModel product;
  final Color primaryColor;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAddToCart;

  const _ProductDetailBody({
    required this.product,
    required this.primaryColor,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Product Image ────────────────────────────────────────
                AspectRatio(
                  aspectRatio: 1,
                  child: product.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppConstants.lightSurface,
                            child: const Center(
                              child: Icon(Icons.image_outlined,
                                  size: 48,
                                  color: AppConstants.lightBorder),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: AppConstants.lightSurface,
                            child: const Center(
                              child: Icon(Icons.image_outlined,
                                  size: 48,
                                  color: AppConstants.lightBorder),
                            ),
                          ),
                        )
                      : Container(
                          color: AppConstants.lightSurface,
                          child: const Center(
                            child: Icon(Icons.image_outlined,
                                size: 48,
                                color: AppConstants.lightBorder),
                          ),
                        ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product name
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppConstants.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Price
                      Text(
                        Formatters.price(product.price),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // VAT badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.lightSurface,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '5% VAT included',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppConstants.lightTextSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Stock indicator
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: product.isLowStock
                                  ? Colors.amber
                                  : product.isInStock
                                      ? const Color(0xFF22C55E)
                                      : Colors.redAccent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            product.isLowStock
                                ? 'Low stock (${product.stock} left)'
                                : product.isInStock
                                    ? 'In stock'
                                    : 'Out of stock',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: product.isLowStock
                                  ? Colors.amber
                                  : product.isInStock
                                      ? const Color(0xFF22C55E)
                                      : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),

                      if (product.description != null) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          product.description!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: AppConstants.lightTextSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // ── Quantity Stepper ───────────────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _StepperButton(
                            icon: Icons.remove,
                            color: primaryColor,
                            onTap: quantity > 1
                                ? () => onQuantityChanged(quantity - 1)
                                : null,
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Container(
                              key: ValueKey(quantity),
                              width: 56,
                              alignment: Alignment.center,
                              child: Text(
                                '$quantity',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppConstants.lightTextPrimary,
                                ),
                              ),
                            ),
                          ),
                          _StepperButton(
                            icon: Icons.add,
                            color: primaryColor,
                            onTap: () => onQuantityChanged(quantity + 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Add to Cart Button ─────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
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
                onPressed: product.isInStock ? onAddToCart : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppConstants.lightBorder,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusSmall),
                  ),
                ),
                child: Text(
                  product.isInStock
                      ? 'Add to Cart · ${Formatters.price(product.price * quantity)}'
                      : 'Out of Stock',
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
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StepperButton({
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animDuration,
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: onTap != null ? color : AppConstants.lightBorder,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: onTap != null ? Colors.white : AppConstants.lightTextSecondary,
          size: 20,
        ),
      ),
    );
  }
}
