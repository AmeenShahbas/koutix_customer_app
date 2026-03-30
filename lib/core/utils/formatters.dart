import 'package:intl/intl.dart';

/// Utility class for formatting values across the app.
class Formatters {
  Formatters._();

  /// Formats price with AED currency: "AED 12.50"
  static String price(double amount) {
    return 'AED ${amount.toStringAsFixed(2)}';
  }

  /// Formats price without currency symbol: "12.50"
  static String priceValue(double amount) {
    return amount.toStringAsFixed(2);
  }

  /// Calculates VAT amount (5%).
  static double vatAmount(double subtotal) {
    return subtotal * 0.05;
  }

  /// Calculates total with VAT.
  static double totalWithVat(double subtotal) {
    return subtotal + vatAmount(subtotal);
  }

  /// Formats distance in km: "1.2 km" or "800 m".
  static String distance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toInt()} m';
  }

  /// Formats date: "Mar 24, 2026"
  static String date(DateTime dateTime) {
    return DateFormat('MMM d, yyyy').format(dateTime);
  }

  /// Formats date and time: "Mar 24, 2026 · 12:30 PM"
  static String dateTime(DateTime dateTime) {
    return '${DateFormat('MMM d, yyyy').format(dateTime)} · ${DateFormat('h:mm a').format(dateTime)}';
  }

  /// Formats time only: "12:30 PM"
  static String time(DateTime dateTime) {
    return DateFormat('h:mm a').format(dateTime);
  }

  /// Formats order ID for display: "#KTX-00001"
  static String orderId(String id) {
    if (id.length > 8) {
      return '#${id.substring(0, 8).toUpperCase()}';
    }
    return '#${id.toUpperCase()}';
  }

  /// Formats phone number: "+971 50 123 4567"
  static String phone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.length >= 12) {
      return '${cleaned.substring(0, 4)} ${cleaned.substring(4, 6)} ${cleaned.substring(6, 9)} ${cleaned.substring(9)}';
    }
    return cleaned;
  }
}
