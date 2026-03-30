import 'package:dio/dio.dart';

/// Stub implementation for web — certificate pinning is not supported.
void setupCertificatePinning(Dio dio) {
  // No-op on web: certificate pinning is handled by the browser.
}
