import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds per-store branding info. Set when entering a store, null on leaving.
class StoreTheme {
  final Color primaryColor;
  final String logoUrl;
  final String storeName;
  final String storeId;

  const StoreTheme({
    required this.primaryColor,
    required this.logoUrl,
    required this.storeName,
    required this.storeId,
  });
}

/// Riverpod StateProvider for the current store theme.
/// - Set on entering a store: ref.read(storeThemeProvider.notifier).state = StoreTheme(...)
/// - Reset on leaving: ref.read(storeThemeProvider.notifier).state = null
final storeThemeProvider = StateProvider<StoreTheme?>((ref) => null);
