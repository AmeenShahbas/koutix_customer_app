import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:flutter_stripe/flutter_stripe.dart';

import 'app.dart';
import 'core/security/secure_storage.dart';
import 'firebase_options.dart';
import 'features/splash/screens/splash_screen.dart';

/// Background FCM handler — must be top-level.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM Background] ${message.messageId}: ${message.data}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── System UI (mobile only) ──────────────────────────────────────────────
  if (!kIsWeb) {
    try {
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF050505),
        systemNavigationBarIconBrightness: Brightness.light,
      ));

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    } catch (e) {
      debugPrint('[SYSTEM UI] Error setting preferences: $e');
    }
  }

  // ── 1. Immediately render Splash Screen ──────────────────────────────────
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SplashScreen(),
  ));

  // Measure start time to guarantee a 3-second display
  final startTime = DateTime.now();

  // ── 2. Load environment variables ────────────────────────────────────────
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('[ENV] Could not load .env file, using defaults: $e');
  }

  // ── 2b. Stripe SDK init ─────────────────────────────────────────────────
  try {
    Stripe.publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
    Stripe.merchantIdentifier = 'merchant.com.koutix';
    await Stripe.instance.applySettings();
  } catch (e) {
    debugPrint('[STRIPE] Initialization failed: $e');
  }

  // ── 3. Firebase init ─────────────────────────────────────────────────────
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('[FIREBASE] Initialization failed: $e');
  }

  // ── 4. FCM setup (not supported on web in the same way) ──────────────────
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      await _setupFCM().timeout(const Duration(seconds: 4), onTimeout: () {
        debugPrint('[FCM] Setup timed out after 4 seconds');
      });
    } catch (e) {
      debugPrint('[FCM] Global setup failed: $e');
    }
  }

  // ── 5. Hive init with encryption ─────────────────────────────────────────
  try {
    await Hive.initFlutter();
    if (!kIsWeb) {
      await _initHiveEncryption();
    } else {
      // On web, open boxes without encryption
      await Hive.openBox('cart');
      await Hive.openBox('scan_cart');
      await Hive.openBox('user_prefs');
    }
  } catch (e) {
    debugPrint('[HIVE] Initialization failed: $e');
    // Final fallback to open boxes unencrypted so app doesn't crash on boot
    try {
      await Hive.openBox('cart');
      await Hive.openBox('scan_cart');
      await Hive.openBox('user_prefs');
    } catch (fallbackError) {
      debugPrint('[HIVE] Fallback open failed: $fallbackError');
    }
  }

  // ── 6. Ensure at least 3 seconds elapsed ─────────────────────────────────
  try {
    final elapsed = DateTime.now().difference(startTime);
    if (elapsed < const Duration(seconds: 3)) {
      await Future.delayed(const Duration(seconds: 3) - elapsed);
    }
  } catch (e) {
    debugPrint('[DELAY] Error in delay logic: $e');
  }

  // ── 7. Render actual App ─────────────────────────────────────────────────
  runApp(const ProviderScope(child: KoutixApp()));
}

/// Initialize Hive encryption: generate or retrieve AES key from secure storage.
/// Includes automatic corrupted box detection, deletion, and recreation recovery.
Future<void> _initHiveEncryption() async {
  String? storedKey;
  try {
    storedKey = await SecureStorage.getHiveKey();
  } catch (e) {
    debugPrint('[HIVE] SecureStorage getHiveKey failed: $e');
  }

  if (storedKey == null) {
    try {
      final key = Hive.generateSecureKey();
      storedKey = base64UrlEncode(key);
      await SecureStorage.saveHiveKey(storedKey);
    } catch (e) {
      debugPrint('[HIVE] SecureStorage saveHiveKey failed: $e');
      // If we cannot save the key, we cannot encrypt. Fallback to unencrypted.
      await Hive.openBox('cart');
      await Hive.openBox('scan_cart');
      await Hive.openBox('user_prefs');
      return;
    }
  }

  try {
    final encryptionKey = base64Url.decode(storedKey);
    final encryptionCipher = HiveAesCipher(encryptionKey);

    // Open encrypted boxes
    await Hive.openBox('cart', encryptionCipher: encryptionCipher);
    await Hive.openBox('scan_cart', encryptionCipher: encryptionCipher);
    await Hive.openBox('user_prefs', encryptionCipher: encryptionCipher);
  } catch (e) {
    debugPrint('[HIVE] Failed to open encrypted boxes: $e. Recreating boxes...');
    // If decryption or opening fails, delete the corrupted boxes from disk and recreate them
    try {
      await Hive.deleteBoxFromDisk('cart');
      await Hive.deleteBoxFromDisk('scan_cart');
      await Hive.deleteBoxFromDisk('user_prefs');

      final key = Hive.generateSecureKey();
      storedKey = base64UrlEncode(key);
      try {
        await SecureStorage.saveHiveKey(storedKey);
      } catch (secErr) {
        debugPrint('[HIVE] SecureStorage saveHiveKey failed during recovery: $secErr');
      }

      final encryptionKey = base64Url.decode(storedKey);
      final encryptionCipher = HiveAesCipher(encryptionKey);
      await Hive.openBox('cart', encryptionCipher: encryptionCipher);
      await Hive.openBox('scan_cart', encryptionCipher: encryptionCipher);
      await Hive.openBox('user_prefs', encryptionCipher: encryptionCipher);
      debugPrint('[HIVE] Recovery successful: recreated boxes.');
    } catch (recoveryError) {
      debugPrint('[HIVE] Recovery failed: $recoveryError. Opening boxes unencrypted as final fallback.');
      // Final fallback to unencrypted boxes so the app doesn't crash on startup
      await Hive.openBox('cart');
      await Hive.openBox('scan_cart');
      await Hive.openBox('user_prefs');
    }
  }
}

/// Setup FCM permissions and foreground presentation with timeout to prevent hangs.
Future<void> _setupFCM() async {
  try {
    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    ).timeout(const Duration(seconds: 3));

    // Get FCM token for this device with timeout
    final token = await messaging.getToken().timeout(const Duration(seconds: 3), onTimeout: () {
      debugPrint('[FCM] Token retrieval timed out');
      return null;
    });
    if (token != null) {
      debugPrint('[FCM] Token: $token');
    }

    // Foreground message presentation options (iOS)
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    ).timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('[FCM] Error in _setupFCM: $e');
  }
}
