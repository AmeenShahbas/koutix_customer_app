import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/utils/formatters.dart';
import '../utils/receipt_generator.dart';
import 'orders_screen.dart';

// ── Order Detail Provider ──────────────────────────────────────────────────
final orderDetailProvider = FutureProvider.autoDispose
    .family<OrderModel, String>((ref, orderId) async {
  final dio = ref.watch(dioProvider);
  final response = await dio.get('${AppConstants.orders}/$orderId');
  return OrderModel.fromJson(response.data['order'] ?? response.data);
});

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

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
        title: const Text('Order Details'),
      ),
      body: orderAsync.when(
        data: (order) => _OrderDetailBody(order: order),
        loading: () => const _OrderDetailShimmer(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              const Text('Failed to load order'),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(orderDetailProvider(orderId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetailBody extends StatelessWidget {
  final OrderModel order;
  const _OrderDetailBody({required this.order});

  @override
  Widget build(BuildContext context) {
    final primaryColor = order.color;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Store Header ──────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: order.storeLogoUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: order.storeLogoUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            color: AppConstants.lightSurface,
                            child: Icon(Icons.store, color: primaryColor),
                          ),
                        )
                      : Container(
                          color: AppConstants.lightSurface,
                          child: Icon(Icons.store, color: primaryColor),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.storeName,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.dateTime(order.createdAt),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: AppConstants.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Status badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: order.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.statusLabel,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: order.statusColor,
                  ),
                ),
              ),
            ],
          ),

          // Accent bar
          Container(
            height: 3,
            margin: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // ── Order ID ─────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Order ID',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: AppConstants.lightTextSecondary,
                ),
              ),
              Text(
                Formatters.orderId(order.id),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.lightTextPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Items Table ──────────────────────────────────────────
          const Text(
            'Items',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppConstants.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 10),

          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
              border: Border.all(color: AppConstants.lightBorder),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: AppConstants.lightSurface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppConstants.radiusSmall),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text(
                          'Item',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.lightTextSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Qty',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.lightTextSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Total',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.lightTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Rows
                ...order.items.map((item) {
                  final i = item is Map ? item : {};
                  final qty = (i['quantity'] ?? 1) as num;
                  final price = (i['price'] ?? 0) as num;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppConstants.lightBorder),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            i['name'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: AppConstants.lightTextPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '$qty',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: AppConstants.lightTextPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            Formatters.price(
                              price.toDouble() * qty.toInt(),
                            ),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.lightTextPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Totals ───────────────────────────────────────────────
          _DetailPriceRow(label: 'Subtotal', value: order.subtotal),
          const SizedBox(height: 6),
          _DetailPriceRow(label: 'VAT (5%)', value: order.vat),
          const Divider(height: 20),
          _DetailPriceRow(
            label: 'Total',
            value: order.total,
            isBold: true,
            color: primaryColor,
          ),

          if (order.paymentMethod != null) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Payment Method',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppConstants.lightTextSecondary,
                  ),
                ),
                Text(
                  order.paymentMethod!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppConstants.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 32),

          // ── Download Receipt ──────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _downloadReceipt(context, primaryColor),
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

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _downloadReceipt(
    BuildContext context,
    Color primaryColor,
  ) async {
    try {
      final path = await ReceiptGenerator.generateAndSave(
        orderData: {
          'orderId': order.id,
          'storeName': order.storeName,
          'storeAddress': order.storeAddress ?? '',
          'items': order.items,
          'subtotal': order.subtotal,
          'vat': order.vat,
          'total': order.total,
          'receiptQrData': order.receiptQrData ?? order.id,
        },
        primaryColor: primaryColor,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt saved to $path')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to generate receipt')),
        );
      }
    }
  }
}

class _DetailPriceRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final Color? color;

  const _DetailPriceRow({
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

class _OrderDetailShimmer extends StatelessWidget {
  const _OrderDetailShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.lightSurface,
      highlightColor: AppConstants.lightBackground,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppConstants.lightSurface,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 16, width: 120, color: AppConstants.lightSurface),
                      const SizedBox(height: 8),
                      Container(height: 12, width: 80, color: AppConstants.lightSurface),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(height: 200, width: double.infinity, color: AppConstants.lightSurface),
          ],
        ),
      ),
    );
  }
}
