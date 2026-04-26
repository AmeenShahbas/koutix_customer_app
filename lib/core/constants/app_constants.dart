import 'dart:ui';

/// Application-wide constants for the Koutix Customer App.
class AppConstants {
  AppConstants._();

  // ── App Info ──────────────────────────────────────────────────────────────
  static const String appName = 'Koutix';
  static const String appVersion = '1.0.0';

  // ── Context A: Home / Discovery (Dark Premium) ───────────────────────────
  static const Color darkBackground = Color(0xFF050505);
  static const Color darkSurface = Color(0xFF111111);
  static const Color darkAccent = Color(0xFFA9ED42);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0x99FFFFFF); // 60% opacity
  static const Color darkCardBg = Color(0xFF111111);
  static const Color darkCardBorder = Color(0x14FFFFFF); // 8% opacity

  // ── Context B: Inside Store (White Clean) ────────────────────────────────
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF8F9FA);
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightTextPrimary = Color(0xFF111111);
  static const Color lightTextSecondary = Color(0xFF6B7280);

  // ── Radius ───────────────────────────────────────────────────────────────
  static const double radiusSmall = 8.0;
  static const double radiusCard = 12.0;
  static const double radiusSheet = 16.0;

  // ── Animation Duration ───────────────────────────────────────────────────
  static const Duration animDuration = Duration(milliseconds: 300);

  // ── Default Country Code ─────────────────────────────────────────────────
  static const String defaultCountryCode = '+971';
  static const List<Map<String, String>> countryCodes = [
    {'code': '+971', 'country': 'UAE', 'flag': '🇦🇪'},
    {'code': '+91', 'country': 'India', 'flag': '🇮🇳'},
    {'code': '+966', 'country': 'Saudi', 'flag': '🇸🇦'},
    {'code': '+968', 'country': 'Oman', 'flag': '🇴🇲'},
    {'code': '+973', 'country': 'Bahrain', 'flag': '🇧🇭'},
    {'code': '+974', 'country': 'Qatar', 'flag': '🇶🇦'},
    {'code': '+965', 'country': 'Kuwait', 'flag': '🇰🇼'},
  ];

  // ── VAT ──────────────────────────────────────────────────────────────────
  static const double vatPercentage = 5.0;

  // ── Carousel ─────────────────────────────────────────────────────────────
  static const Duration carouselAutoAdvance = Duration(seconds: 3);
  static const double carouselHeight = 200.0;

  // ── Store Proximity Radius ───────────────────────────────────────────────
  static const double nearbyRadiusKm = 20.0;

  // ── API Endpoints ────────────────────────────────────────────────────────
  static const String storesPromoted = 'v1/stores/promoted';
  static const String storesNearby = 'v1/stores/nearby';
  static const String storesCustomer = 'v1/stores/customer';
  static const String storeDetail = 'v1/stores';
  static const String products = 'v1/products';
  static const String categories = 'v1/categories';
  static const String paymentSession = 'v1/payments/session';
  static const String paymentVerify = 'v1/payments/verify';
  static const String orders = 'v1/orders';
  static const String userProfile = 'auth/customer/profile';

  // ── FCM Messages ─────────────────────────────────────────────────────────
  static const Map<String, String> fcmMessages = {
    'confirmed': 'Your order is confirmed! We are preparing it now.',
    'ready': 'Your order is ready. Walk straight out — no queue!',
    'delivered': 'Payment confirmed! You are all set. No waiting, no queue!',
  };

  // ── Deep Link ────────────────────────────────────────────────────────────
  static const String paymentCallbackScheme = 'koutix';
  static const String paymentCallbackHost = 'payment-callback';
}
