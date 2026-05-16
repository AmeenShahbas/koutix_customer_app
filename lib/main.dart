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
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF050505),
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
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
  } catch (_) {
    debugPrint('[ENV] Could not load .env file, using defaults');
  }

  // ── 2b. Stripe SDK init ─────────────────────────────────────────────────
  Stripe.publishableKey = dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
  Stripe.merchantIdentifier = 'merchant.com.koutix';
  await Stripe.instance.applySettings();

  // ── 3. Firebase init ─────────────────────────────────────────────────────
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ── 4. FCM setup (not supported on web in the same way) ──────────────────
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    await _setupFCM();
  }

  // ── 5. Hive init with encryption ─────────────────────────────────────────
  await Hive.initFlutter();
  if (!kIsWeb) {
    await _initHiveEncryption();
  } else {
    // On web, open boxes without encryption
    await Hive.openBox('cart');
    await Hive.openBox('scan_cart');
    await Hive.openBox('user_prefs');
  }

  // ── 6. Ensure at least 3 seconds elapsed ─────────────────────────────────
  final elapsed = DateTime.now().difference(startTime);
  if (elapsed < const Duration(seconds: 3)) {
    await Future.delayed(const Duration(seconds: 3) - elapsed);
  }

  // ── 7. Render actual App ─────────────────────────────────────────────────
  runApp(const ProviderScope(child: KoutixApp()));
}

/// Initialize Hive encryption: generate or retrieve AES key from secure storage.
Future<void> _initHiveEncryption() async {
  String? storedKey = await SecureStorage.getHiveKey();
  if (storedKey == null) {
    final key = Hive.generateSecureKey();
    storedKey = base64UrlEncode(key);
    await SecureStorage.saveHiveKey(storedKey);
  }

  final encryptionKey = base64Url.decode(storedKey);
  final encryptionCipher = HiveAesCipher(encryptionKey);

  // Open encrypted boxes
  await Hive.openBox('cart', encryptionCipher: encryptionCipher);
  await Hive.openBox('scan_cart', encryptionCipher: encryptionCipher);
  await Hive.openBox('user_prefs', encryptionCipher: encryptionCipher);
}

/// Setup FCM permissions and foreground presentation.
Future<void> _setupFCM() async {
  final messaging = FirebaseMessaging.instance;

  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  // Get FCM token for this device
  final token = await messaging.getToken();
  debugPrint('[FCM] Token: $token');

  // Foreground message presentation options (iOS)
  await messaging.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );
}
