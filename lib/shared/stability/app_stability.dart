import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../app_screen_background.dart';

/// Global guards so widget/async failures show a friendly screen instead of
/// a grey crash screen, and so startup never blocks indefinitely.
class AppStability {
  AppStability._();

  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    _initialized = true;

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      if (kReleaseMode) {
        debugPrint('FlutterError: ${details.exceptionAsString()}');
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught async error: $error\n$stack');
      return true;
    };

    ErrorWidget.builder = (details) {
      if (kDebugMode) {
        return ErrorWidget(details.exception);
      }
      return FriendlyErrorScreen(details: details);
    };
  }

  /// Runs [bootstrap] inside a guarded zone so uncaught async errors are logged.
  static void run(Future<void> Function() bootstrap) {
    runZonedGuarded(
      () {
        bootstrap();
      },
      (error, stack) {
        debugPrint('Zone error: $error\n$stack');
      },
    );
  }
}

/// Shown in release/profile when a widget fails to build.
class FriendlyErrorScreen extends StatelessWidget {
  final FlutterErrorDetails? details;

  const FriendlyErrorScreen({super.key, this.details});

  void _retry() {
    try {
      final route = Get.currentRoute;
      if (route.isNotEmpty && route != Routes.splash) {
        Get.offAllNamed(route);
        return;
      }
    } catch (_) {}
    Get.offAllNamed(Routes.splash);
  }

  void _goHome() {
    try {
      Get.offAllNamed(Routes.home);
    } catch (_) {
      Get.offAllNamed(Routes.splash);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appScreenBackground,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 56,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Something went wrong',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please try again. The app will keep running smoothly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _retry,
                      child: const Text('Retry'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _goHome,
                      child: const Text('Go Home'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
