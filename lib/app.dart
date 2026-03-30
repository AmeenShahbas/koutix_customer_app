import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/store_theme_provider.dart';
import 'core/constants/app_constants.dart';
import 'router/app_router.dart';

class KoutixApp extends ConsumerStatefulWidget {
  const KoutixApp({super.key});

  @override
  ConsumerState<KoutixApp> createState() => _KoutixAppState();
}

class _KoutixAppState extends ConsumerState<KoutixApp> {
  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _setupForegroundFCM();
      _handleInitialMessage();
    }
  }

  /// Handle FCM messages when app is in foreground — show overlay banner.
  void _setupForegroundFCM() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title = message.notification?.title ?? 'Koutix';
      final body = message.notification?.body ?? '';
      _showFCMBanner(title, body, message.data);
    });

    // Handle when user taps notification while app is in background.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap(message.data);
    });
  }

  /// Handle notification that launched the app from terminated state.
  Future<void> _handleInitialMessage() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();
    if (message != null) {
      _handleNotificationTap(message.data);
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final orderId = data['orderId'] as String?;
    if (orderId != null && mounted) {
      final router = ref.read(appRouterProvider);
      router.push('/order/$orderId');
    }
  }

  void _showFCMBanner(String title, String body, Map<String, dynamic> data) {
    if (!mounted) return;

    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _FCMBanner(
        title: title,
        body: body,
        onTap: () {
          entry.remove();
          _handleNotificationTap(data);
        },
        onDismiss: () => entry.remove(),
      ),
    );

    overlay.insert(entry);

    // Auto-dismiss after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (entry.mounted) {
        entry.remove();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final storeTheme = ref.watch(storeThemeProvider);

    // Use dark theme by default, switch to store-branded light theme inside a store.
    final theme = storeTheme != null
        ? AppTheme.storeTheme(storeTheme.primaryColor)
        : AppTheme.darkTheme;

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: theme,
      routerConfig: router,
    );
  }
}

/// Animated FCM notification banner overlay.
class _FCMBanner extends StatefulWidget {
  final String title;
  final String body;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _FCMBanner({
    required this.title,
    required this.body,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  State<_FCMBanner> createState() => _FCMBannerState();
}

class _FCMBannerState extends State<_FCMBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppConstants.animDuration,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _controller.forward();

    // Auto-dismiss with fade out
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _controller.reverse().then((_) => widget.onDismiss());
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Positioned(
      top: topPadding + 8,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: widget.onTap,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(AppConstants.radiusCard),
              color: AppConstants.darkSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppConstants.darkAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
                      ),
                      child: const Icon(
                        Icons.notifications_rounded,
                        color: AppConstants.darkAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.darkTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.body,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppConstants.darkTextSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
