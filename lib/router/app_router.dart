import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/app_providers.dart';
import '../features/auth/screens/phone_screen.dart';
import '../features/auth/screens/otp_screen.dart';
import '../features/auth/screens/profile_setup_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/nearby/presentation/screens/nearby_stores_screen.dart';
import '../features/store/screens/store_detail_screen.dart';
import '../features/catalog/screens/catalog_screen.dart';
import '../features/catalog/screens/product_detail_screen.dart';
import '../features/scan/screens/scan_screen.dart';
import '../features/scan/screens/scan_cart_screen.dart';
import '../features/checkout/screens/checkout_screen.dart';
import '../features/checkout/screens/payment_webview_screen.dart';
import '../features/checkout/screens/order_success_screen.dart';
import '../features/orders/screens/orders_screen.dart';
import '../features/orders/screens/order_detail_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/phone',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      final isAuthRoute = state.matchedLocation == '/phone' ||
          state.matchedLocation == '/otp' ||
          state.matchedLocation == '/profile-setup';

      if (!isLoggedIn && !isAuthRoute) {
        return '/phone';
      }
      if (isLoggedIn && state.matchedLocation == '/phone') {
        return '/home';
      }
      return null;
    },
    routes: [
      // ── Auth Routes ──────────────────────────────────────────────────────
      GoRoute(
        path: '/phone',
        name: 'phone',
        builder: (context, state) => const PhoneScreen(),
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (context, state) {
          final verificationId = state.extra as String? ?? '';
          final phoneNumber = state.uri.queryParameters['phone'] ?? '';
          return OtpScreen(
            verificationId: verificationId,
            phoneNumber: phoneNumber,
          );
        },
      ),
      GoRoute(
        path: '/profile-setup',
        name: 'profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),

      // ── Home ─────────────────────────────────────────────────────────────
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      // ── Nearby Stores Map ───────────────────────────────────────────────
      GoRoute(
        path: '/nearby',
        name: 'nearby',
        builder: (context, state) => const NearbyStoresScreen(),
      ),

      // ── Store Detail ─────────────────────────────────────────────────────
      GoRoute(
        path: '/store/:storeId',
        name: 'store-detail',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          return StoreDetailScreen(storeId: storeId);
        },
      ),

      // ── Catalog ──────────────────────────────────────────────────────────
      GoRoute(
        path: '/catalog/:storeId',
        name: 'catalog',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          return CatalogScreen(storeId: storeId);
        },
      ),
      GoRoute(
        path: '/product/:storeId/:productId',
        name: 'product-detail',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          final productId = state.pathParameters['productId']!;
          return ProductDetailScreen(
            storeId: storeId,
            productId: productId,
          );
        },
      ),

      // ── Scan-and-Go ──────────────────────────────────────────────────────
      GoRoute(
        path: '/scan/:storeId',
        name: 'scan',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          return ScanScreen(storeId: storeId);
        },
      ),
      GoRoute(
        path: '/scan-cart/:storeId',
        name: 'scan-cart',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          return ScanCartScreen(storeId: storeId);
        },
      ),

      // ── Checkout ─────────────────────────────────────────────────────────
      GoRoute(
        path: '/checkout/:storeId',
        name: 'checkout',
        builder: (context, state) {
          final storeId = state.pathParameters['storeId']!;
          final orderType = state.uri.queryParameters['type'] ?? 'scan';
          return CheckoutScreen(storeId: storeId, orderType: orderType);
        },
      ),
      GoRoute(
        path: '/payment-webview',
        name: 'payment-webview',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PaymentWebViewScreen(
            redirectUrl: extra['redirectUrl'] as String,
            orderId: extra['orderId'] as String,
            storeId: extra['storeId'] as String,
          );
        },
      ),
      GoRoute(
        path: '/order-success',
        name: 'order-success',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return OrderSuccessScreen(orderData: extra);
        },
      ),

      // ── Orders ───────────────────────────────────────────────────────────
      GoRoute(
        path: '/orders',
        name: 'orders',
        builder: (context, state) => const OrdersScreen(),
      ),
      GoRoute(
        path: '/order/:orderId',
        name: 'order-detail',
        builder: (context, state) {
          final orderId = state.pathParameters['orderId']!;
          return OrderDetailScreen(orderId: orderId);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF050505),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              state.error?.toString() ?? 'Page not found',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go('/home'),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
});
