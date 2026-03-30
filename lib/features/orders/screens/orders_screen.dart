import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/utils/formatters.dart';

// ── Order Model ────────────────────────────────────────────────────────────
class OrderModel {
  final String id;
  final String storeId;
  final String storeName;
  final String storeLogoUrl;
  final String storePrimaryColor;
  final String status;
  final double total;
  final int itemCount;
  final DateTime createdAt;
  final List<dynamic> items;
  final double subtotal;
  final double vat;
  final String? paymentMethod;
  final String? receiptQrData;
  final String? storeAddress;

  OrderModel({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.storeLogoUrl,
    required this.storePrimaryColor,
    required this.status,
    required this.total,
    required this.itemCount,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    required this.vat,
    this.paymentMethod,
    this.receiptQrData,
    this.storeAddress,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] ?? json['_id'] ?? '',
      storeId: json['storeId'] ?? '',
      storeName: json['storeName'] ?? '',
      storeLogoUrl: json['storeLogoUrl'] ?? json['storeLogo'] ?? '',
      storePrimaryColor: json['storePrimaryColor'] ?? '#A9ED42',
      status: json['status'] ?? 'pending',
      total: (json['total'] ?? 0).toDouble(),
      itemCount: json['itemCount'] ?? (json['items'] as List?)?.length ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      items: json['items'] ?? [],
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      vat: (json['vat'] ?? 0).toDouble(),
      paymentMethod: json['paymentMethod'],
      receiptQrData: json['receiptQrData'],
      storeAddress: json['storeAddress'],
    );
  }

  Color get color {
    try {
      return Color(int.parse(storePrimaryColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppConstants.darkAccent;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'completed':
        return 'Completed';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Pending';
    }
  }

  Color get statusColor {
    switch (status) {
      case 'confirmed':
      case 'completed':
      case 'delivered':
        return const Color(0xFF22C55E);
      case 'preparing':
      case 'ready':
        return Colors.amber;
      case 'cancelled':
        return Colors.redAccent;
      default:
        return AppConstants.lightTextSecondary;
    }
  }
}

// ── Providers ──────────────────────────────────────────────────────────────
final ordersProvider =
    FutureProvider.autoDispose<List<OrderModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get(AppConstants.orders);
    final list = (response.data['orders'] ?? response.data) as List;
    final orders = list.map((e) => OrderModel.fromJson(e)).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  } catch (_) {
    return [];
  }
});

// ── Orders Screen ──────────────────────────────────────────────────────────
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);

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
        title: const Text(
          'My Orders',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppConstants.lightTextPrimary,
          ),
        ),
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: AppConstants.lightBorder,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No orders yet',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your order history will appear here',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) =>
                _OrderCard(order: orders[index]),
          );
        },
        loading: () => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          itemBuilder: (_, __) => _OrderCardShimmer(),
        ),
        error: (_, __) => const Center(
          child: Text('Failed to load orders'),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppConstants.lightBackground,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          border: Border.all(color: AppConstants.lightBorder),
        ),
        child: Row(
          children: [
            // Store logo
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: order.color.withValues(alpha: 0.3),
                ),
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: order.storeLogoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppConstants.lightSurface,
                    child: Icon(Icons.store, size: 20, color: order.color),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppConstants.lightSurface,
                    child: Icon(Icons.store, size: 20, color: order.color),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.storeName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${Formatters.date(order.createdAt)} · ${order.itemCount} items',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppConstants.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Total + Status
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.price(order.total),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: order.statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    order.statusLabel,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: order.statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCardShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.lightSurface,
      highlightColor: AppConstants.lightBackground,
      child: Container(
        height: 80,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppConstants.lightSurface,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
        ),
      ),
    );
  }
}
