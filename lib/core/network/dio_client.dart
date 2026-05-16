import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Conditional import: dart:io-based adapter only on non-web platforms.
import 'dio_client_stub.dart'
    if (dart.library.io) 'dio_client_native.dart' as platform;

/// Resolves the API base URL per platform.
/// - Flutter Web         → http://localhost:5000/api
/// - Android emulator    → http://10.0.2.2:5000/api  (host loopback)
/// - iOS sim / desktop   → http://localhost:5000/api
/// - Real device / prod  → set API_BASE_URL in .env
String _resolveBaseUrl() {
  final fromEnv = dotenv.env['API_BASE_URL'];
  if (fromEnv != null && fromEnv.isNotEmpty) {
    return fromEnv;
  }
  if (kIsWeb) {
    return 'http://localhost:5000/api';
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:5000/api';
  }
  return 'http://localhost:5000/api';
}

/// Configured Dio client with Firebase token interceptor and certificate pinning.
class DioClient {
  static Dio? _instance;

  DioClient._();

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    String baseUrl = _resolveBaseUrl();
    if (!baseUrl.endsWith('/')) {
      baseUrl += '/';
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // ── Firebase Token Interceptor ─────────────────────────────────────────
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              // Always get a fresh token
              final token = await user.getIdToken(true);
              options.headers['Authorization'] = 'Bearer $token';
            }
          } catch (_) {
            // If token fetch fails, continue without auth header
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            // Token expired or invalid — could trigger re-auth flow
          }
          handler.next(error);
        },
      ),
    );

    // ── Logging (debug only) ───────────────────────────────────────────────
    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        error: true,
        logPrint: (obj) {
          // Only log in debug mode
          assert(() {
            // ignore: avoid_print
            print(obj);
            return true;
          }());
        },
      ),
    );

    // ── Certificate Pinning (native only) ──────────────────────────────────
    if (!kIsWeb) {
      platform.setupCertificatePinning(dio);
    }

    return dio;
  }

  /// Reset the Dio instance (useful for testing or re-configuration).
  static void reset() {
    _instance?.close();
    _instance = null;
  }
}
