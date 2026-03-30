import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Native (iOS/Android/Desktop) certificate pinning implementation.
void setupCertificatePinning(Dio dio) {
  final primaryPin = dotenv.env['API_CERT_PIN_PRIMARY'] ?? '';
  final backupPin = dotenv.env['API_CERT_PIN_BACKUP'] ?? '';

  if (primaryPin.isEmpty && backupPin.isEmpty) return;

  (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) {
      // Only pin the API domain
      if (!host.contains('koutix.com')) return true;
      // Validate certificate PEM against known pins
      final certPem = cert.pem;
      if (certPem.contains(primaryPin) ||
          (backupPin.isNotEmpty && certPem.contains(backupPin))) {
        return true;
      }
      return false;
    };
    return client;
  };
}
