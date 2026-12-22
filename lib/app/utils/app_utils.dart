import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/localization_controller.dart';
import '../data/api_config.dart';
import '../routes/app_pages.dart';

/// Common utility functions used across the app
class AppUtils {
  // Private constructor to prevent instantiation
  AppUtils._();

  /// Translate a key to the current language
  static String tr(String key) {
    try {
      final localizationCtrl = Get.find<LocalizationController>();
      return localizationCtrl.translate(key);
    } catch (e) {
      return key;
    }
  }

  /// Translate with dynamic keys (example: 'home.title')
  static String translate(String key) => tr(key);

  /// True for PHP/Laravel/stack-trace style messages that users should never see.
  static bool isTechnicalErrorMessage(String message) {
    final text = message.trim();
    if (text.isEmpty) return true;
    final lower = text.toLowerCase();
    return lower.contains('does not exist') ||
        lower.contains('undefined method') ||
        lower.contains('call to undefined') ||
        lower.contains('call to a member') ||
        lower.contains('sqlstate') ||
        lower.contains('stack trace') ||
        lower.contains('fatal error') ||
        lower.contains('syntax error') ||
        lower.contains('uncaught') ||
        lower.contains('badmethodcall') ||
        lower.contains('app\\http') ||
        lower.contains('app/http') ||
        lower.contains('illuminate\\') ||
        RegExp(r'\.php\b').hasMatch(lower) ||
        RegExp(r'::\w+').hasMatch(text) ||
        RegExp(r'class\s+\S+\s+not found', caseSensitive: false).hasMatch(text);
  }

  /// Replace raw/technical server text with a localized friendly message.
  static String sanitizeErrorMessage(
    String? message, {
    String fallbackKey = 'something_went_wrong',
  }) {
    final fallback = tr(fallbackKey);
    if (message == null) return fallback;
    final text = message.trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return fallback;
    if (isTechnicalErrorMessage(text)) {
      return tr('server_error_try_later');
    }
    return text;
  }

  /// Pull a readable message from API JSON (`message` and/or `errors`).
  static String apiErrorMessage(
    dynamic response, {
    String fallbackKey = 'something_went_wrong',
  }) {
    final fallback = tr(fallbackKey);
    if (response is! Map) return fallback;

    final message = response['message'];
    if (message is String && message.trim().isNotEmpty) {
      return sanitizeErrorMessage(message, fallbackKey: fallbackKey);
    }
    if (message != null && message is! Map && message is! List) {
      final text = message.toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return sanitizeErrorMessage(text, fallbackKey: fallbackKey);
      }
    }

    final errors = response['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final parts = <String>[];
      errors.forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          parts.add(value.first.toString());
        } else if (value != null) {
          parts.add(value.toString());
        }
      });
      if (parts.isNotEmpty) {
        return sanitizeErrorMessage(parts.join('\n'), fallbackKey: fallbackKey);
      }
    }
    if (errors is List && errors.isNotEmpty) {
      return sanitizeErrorMessage(
        errors.map((e) => e.toString()).join('\n'),
        fallbackKey: fallbackKey,
      );
    }
    if (errors is String && errors.trim().isNotEmpty) {
      return sanitizeErrorMessage(errors, fallbackKey: fallbackKey);
    }

    return fallback;
  }

  /// Resolve relative media paths against the API host (without `/api/v1`).
  static String resolveMediaUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return trimmed;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final apiBase = ApiConfig().baseUrl;
    final host = apiBase.replaceFirst(RegExp(r'/api/v1/?$'), '');
    if (trimmed.startsWith('/')) return '$host$trimmed';
    return '$host/$trimmed';
  }

  // ── Snackbar helpers ────────────────────────────────────────────────────────

  static const _snackMargin = EdgeInsets.fromLTRB(16, 52, 16, 0);
  static const _snackRadius = 12.0;

  static void _showSnackbar({
    required String title,
    required String message,
    required Color backgroundColor,
    required IconData icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    final safeTitle = title.trim().isEmpty ? tr('info') : title.trim();
    final safeMessage = message.trim().isEmpty
        ? tr('something_went_wrong')
        : message.trim();

    // Avoid overlay null when dialog / bottom-sheet is closing.
    Future.delayed(Duration.zero, () {
      try {
        if (Get.isSnackbarOpen == true) {
          Get.closeAllSnackbars();
        }
      } catch (_) {}
      Get.snackbar(
        safeTitle,
        safeMessage,
        snackPosition: SnackPosition.TOP,
        backgroundColor: backgroundColor,
        colorText: Colors.white,
        icon: Icon(icon, color: Colors.white, size: 26),
        borderRadius: _snackRadius,
        margin: _snackMargin,
        duration: duration,
        isDismissible: true,
        forwardAnimationCurve: Curves.easeOutCubic,
      );
    });
  }

  /// Green success toast — shown at TOP, never behind Android nav bar
  static void showSuccess(String message, {String? title}) {
    _showSnackbar(
      title: title ?? tr('success'),
      message: message,
      backgroundColor: const Color(0xFF2E7D32),
      icon: Icons.check_circle_outline_rounded,
    );
  }

  /// Red error toast
  static void showError(String message, {String? title}) {
    _showSnackbar(
      title: title ?? tr('error'),
      message: message,
      backgroundColor: const Color(0xFFC62828),
      icon: Icons.error_outline_rounded,
      duration: const Duration(seconds: 4),
    );
  }

  /// Amber warning toast
  static void showWarning(String message, {String? title}) {
    _showSnackbar(
      title: title ?? tr('warning'),
      message: message,
      backgroundColor: const Color(0xFFE65100),
      icon: Icons.warning_amber_rounded,
    );
  }

  /// Blue info toast — shown at TOP
  static void showInfo(String message, {String? title}) {
    _showSnackbar(
      title: title ?? tr('info'),
      message: message,
      backgroundColor: const Color(0xFF1565C0),
      icon: Icons.info_outline_rounded,
    );
  }

  /// Show loading dialog. Auto-closes after [timeout] so a missed closeDialog()
  /// cannot leave the app stuck on a grey overlay.
  static void showLoadingDialog({
    String? message,
    Duration timeout = const Duration(seconds: 45),
  }) {
    // Avoid stacked loaders if a previous one failed to close.
    closeDialog();
    Get.dialog(
      Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(message ?? tr('checking_profile')),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
    Future<void>.delayed(timeout, () {
      if (Get.isDialogOpen == true) {
        closeDialog();
      }
    });
  }

  /// Close dialog (safe). Retries briefly — GetX can report isDialogOpen=false
  /// while the loading dialog is still visible during route transitions.
  static void closeDialog() {
    for (var i = 0; i < 4; i++) {
      try {
        if (Get.isDialogOpen == true) {
          Get.back();
          continue;
        }
      } catch (_) {}
      break;
    }
  }

  /// Dismiss soft keyboard on any screen (tabs, route pop, etc.).
  static final RegExp _devanagari = RegExp(r'[\u0900-\u097F]');

  static bool get isEnglishUi => Get.locale?.languageCode == 'en';

  static bool hasDevanagari(String text) => _devanagari.hasMatch(text);

  /// Admin content (about, features) is Hindi-only on the API; in English
  /// mode show the bundled English copy instead of Devanagari text.
  static String localizedApiText(String apiText, String fallbackKey) {
    final text = apiText.trim();
    if (text.isEmpty || (isEnglishUi && hasDevanagari(text))) {
      return fallbackKey.tr;
    }
    return text;
  }

  static void hideKeyboard() {
    try {
      FocusManager.instance.primaryFocus?.unfocus();
    } catch (_) {}
    try {
      SystemChannels.textInput.invokeMethod('TextInput.hide');
    } catch (_) {}
  }

  /// Back often restores focus after the pop animation — dismiss again.
  static void _hideKeyboardAfterBack() {
    WidgetsBinding.instance.addPostFrameCallback((_) => hideKeyboard());
    Future<void>.delayed(const Duration(milliseconds: 100), hideKeyboard);
    Future<void>.delayed(const Duration(milliseconds: 280), hideKeyboard);
  }

  /// Safe in-app back for AppBar / chevron icons.
  /// Never exits the whole app — pops one route, or returns to Home.
  static void safeBack<T>([T? result]) {
    hideKeyboard();
    try {
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
      if (Get.isDialogOpen == true) {
        Get.back(result: result);
        _hideKeyboardAfterBack();
        return;
      }
      if (Get.isBottomSheetOpen == true) {
        Get.back(result: result);
        _hideKeyboardAfterBack();
        return;
      }

      final nav = Get.key.currentState;
      if (nav != null && nav.canPop()) {
        Get.back(result: result);
        _hideKeyboardAfterBack();
        return;
      }

      final ctx = Get.context;
      if (ctx != null && Navigator.of(ctx).canPop()) {
        Navigator.of(ctx).pop(result);
        _hideKeyboardAfterBack();
        return;
      }

      // No route to pop — keep user inside the app
      final route = Get.currentRoute;
      if (route.startsWith('/employer')) {
        return;
      }
      if (route == Routes.home ||
          route == Routes.login ||
          route == Routes.register ||
          route == Routes.otp ||
          route == Routes.splash ||
          route == Routes.language ||
          route == Routes.createProfile ||
          route == Routes.accountSelection ||
          route == Routes.welcome) {
        return;
      }
      Get.offAllNamed(Routes.home);
    } catch (_) {
      try {
        if (Get.key.currentState?.canPop() == true) {
          Get.back(result: result);
        }
      } catch (_) {}
    }
  }

  /// Show confirmation dialog
  static Future<bool> showConfirmDialog({
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
  }) async {
    final result = await Get.defaultDialog<bool>(
      title: title,
      content: Text(message),
      confirm: ElevatedButton(
        onPressed: () => Get.back(result: true),
        child: Text(confirmText ?? tr('yes')),
      ),
      cancel: OutlinedButton(
        onPressed: () => Get.back(result: false),
        child: Text(cancelText ?? tr('no')),
      ),
    );
    return result ?? false;
  }

  /// Format date to string
  static String formatDate(DateTime date, {String format = 'dd/MM/yyyy'}) {
    try {
      return DateFormat(format).format(date);
    } catch (e) {
      return date.toString();
    }
  }

  /// Format date time to string
  static String formatDateTime(
    DateTime dateTime, {
    String format = 'dd/MM/yyyy HH:mm',
  }) {
    try {
      return DateFormat(format).format(dateTime);
    } catch (e) {
      return dateTime.toString();
    }
  }

  /// Check if email is valid
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  /// Check if password is strong
  static bool isStrongPassword(String password) {
    return password.length >= 8 &&
        password.contains(RegExp(r'[A-Z]')) &&
        password.contains(RegExp(r'[a-z]')) &&
        password.contains(RegExp(r'[0-9]'));
  }

  /// Validate password strength
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain uppercase letter';
    }
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain lowercase letter';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain number';
    }
    return null;
  }

  /// Validate email
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!isValidEmail(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  /// Format currency
  static String formatCurrency(double amount, {String currency = '\$'}) {
    return '$currency${amount.toStringAsFixed(2)}';
  }

  /// Format large numbers with K, M, B
  static String formatLargeNumber(int number) {
    if (number >= 1000000000) {
      return '${(number / 1000000000).toStringAsFixed(1)}B';
    } else if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  /// Remove extra spaces
  static String removeExtraSpaces(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Capitalize first letter
  static String capitalize(String text) {
    if (text.isEmpty) return '';
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  /// Check if string is empty or null
  static bool isEmpty(String? text) {
    return text == null || text.trim().isEmpty;
  }

  /// Get initials from name
  static String getInitials(String name) {
    final parts = name.split(' ');
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  /// Open URL (add this to pubspec.yaml: url_launcher)
  // static Future<void> openUrl(String url) async {
  //   if (await canLaunch(url)) {
  //     await launch(url);
  //   }
  // }

  /// Copy to clipboard
  // static void copyToClipboard(String text) {
  //   Clipboard.setData(ClipboardData(text: text));
  //   showSuccess('Copied to clipboard');
  // }

  /// Get device info
  // static Future<String> getDeviceInfo() async {
  //   final deviceInfo = DeviceInfoPlugin();
  //   if (GetPlatform.isAndroid) {
  //     final info = await deviceInfo.androidInfo;
  //     return info.model;
  //   } else if (GetPlatform.isIOS) {
  //     final info = await deviceInfo.iosInfo;
  //     return info.model;
  //   }
  //   return 'Unknown';
  // }

  /// Debug log
  static void debugLog(String message) {
    if (GetPlatform.isWeb == false) {
      // Only log in debug mode
      assert(() {
        print('🔍 DEBUG: $message');
        return true;
      }());
    }
  }

  /// Error log
  static void errorLog(String message) {
    print('❌ ERROR: $message');
  }

  /// Success log
  static void successLog(String message) {
    print('✓ SUCCESS: $message');
  }
}
