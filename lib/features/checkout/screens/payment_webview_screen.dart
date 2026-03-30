import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';

class PaymentWebViewScreen extends ConsumerStatefulWidget {
  final String redirectUrl;
  final String orderId;
  final String storeId;

  const PaymentWebViewScreen({
    super.key,
    required this.redirectUrl,
    required this.orderId,
    required this.storeId,
  });

  @override
  ConsumerState<PaymentWebViewScreen> createState() =>
      _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends ConsumerState<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (request) {
            // Intercept deep link callback
            if (request.url
                .startsWith('${AppConstants.paymentCallbackScheme}://')) {
              _handlePaymentCallback(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
  }

  Future<void> _handlePaymentCallback(String url) async {
    final uri = Uri.parse(url);
    final paymentId = uri.queryParameters['paymentId'];

    if (paymentId == null) {
      _showError('Payment ID not found. Please try again.');
      return;
    }

    setState(() => _isVerifying = true);

    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post(
        AppConstants.paymentVerify,
        data: {
          'paymentId': paymentId,
          'storeId': widget.storeId,
        },
      );

      if (!mounted) return;

      final orderData = response.data;

      // Navigate to success screen
      context.go(
        '/order-success',
        extra: {
          'orderId': widget.orderId,
          'storeId': widget.storeId,
          'paymentId': paymentId,
          ...Map<String, dynamic>.from(orderData),
        },
      );
    } on DioException catch (e) {
      if (mounted) {
        _showError(
          e.response?.data?['message'] ??
              'Payment verification failed. Please contact support.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showError('Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  void _showError(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final storeTheme = ref.read(storeThemeProvider);
        final primaryColor =
            storeTheme?.primaryColor ?? AppConstants.darkAccent;

        return AlertDialog(
          backgroundColor: AppConstants.lightBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          ),
          title: const Text(
            'Payment Error',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppConstants.lightTextPrimary,
            ),
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: AppConstants.lightTextSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                context.pop(); // Go back to checkout
              },
              child: const Text(
                'Go Back',
                style: TextStyle(fontFamily: 'Inter'),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // Retry by reloading the WebView
                _controller.loadRequest(Uri.parse(widget.redirectUrl));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppConstants.radiusSmall),
                ),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(fontFamily: 'Inter'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      appBar: AppBar(
        backgroundColor: AppConstants.lightBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close, size: 22),
          onPressed: () => _showCancelDialog(),
        ),
        title: const Text('Secure Payment'),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),

          if (_isLoading || _isVerifying)
            Container(
              color: AppConstants.lightBackground.withValues(alpha: 0.8),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: primaryColor),
                    const SizedBox(height: 16),
                    Text(
                      _isVerifying ? 'Verifying payment...' : 'Loading...',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        color: AppConstants.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppConstants.lightBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
        ),
        title: const Text(
          'Cancel Payment?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            color: AppConstants.lightTextPrimary,
          ),
        ),
        content: const Text(
          'Are you sure you want to cancel the payment?',
          style: TextStyle(
            fontFamily: 'Inter',
            color: AppConstants.lightTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue Payment'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.pop();
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}
