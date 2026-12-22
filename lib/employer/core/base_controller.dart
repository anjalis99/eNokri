import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../network/api_exception.dart';
import '../localization/translation_keys.dart';
import '../routes/app_routes.dart';
import '../storage/app_preferences.dart';
import '../theme/app_colors.dart';
import '../utils/user_friendly_message.dart';

enum ViewState { idle, loading, success, error, empty }

abstract class BaseController extends GetxController {
  final _viewState = ViewState.idle.obs;
  final _errorMessage = ''.obs;

  ViewState get viewState => _viewState.value;
  String get errorMessage => _errorMessage.value;

  bool get isLoading => _viewState.value == ViewState.loading;
  bool get isSuccess => _viewState.value == ViewState.success;
  bool get isError => _viewState.value == ViewState.error;
  bool get isEmpty => _viewState.value == ViewState.empty;
  bool get isIdle => _viewState.value == ViewState.idle;

  void setLoading() {
    _viewState.value = ViewState.loading;
    _errorMessage.value = '';
  }

  void setSuccess() => _viewState.value = ViewState.success;

  void setEmpty() => _viewState.value = ViewState.empty;

  void setIdle() => _viewState.value = ViewState.idle;

  void setError(String message) {
    _viewState.value = ViewState.error;
    _errorMessage.value = message;
  }

  void handleException(Object e) {
    if (isClosed) return;
    if (e is ApiException) {
      final friendly = UserFriendlyMessage.fromException(e);
      setError(friendly);
      // Pass already-resolved text; showError would re-map via fromRaw.
      _showErrorSnackbar(friendly);
      if (e.type == ApiExceptionType.unauthorized) {
        _handleUnauthorized();
      }
    } else {
      final msg = TKeys.somethingWentWrong.tr;
      setError(msg);
      _showErrorSnackbar(msg);
    }
  }

  static bool _redirectingToLogin = false;

  void _handleUnauthorized() {
    // Session already cleared (e.g. user logged out) — ignore in-flight 401s.
    // Also never bounce /login → /login (disposes AuthController mid-TextField).
    if (!AppPreferences.isLoggedIn()) return;

    final route = Get.currentRoute;
    const authRoutes = {
      AppRoutes.login,
      AppRoutes.signup,
      AppRoutes.otpVerification,
      AppRoutes.splash,
      AppRoutes.language,
      AppRoutes.profileSetup,
    };
    if (authRoutes.contains(route)) return;
    if (_redirectingToLogin) return;

    _redirectingToLogin = true;
    AppPreferences.clearAll();
    Future.microtask(() {
      try {
        if (Get.currentRoute != AppRoutes.login) {
          Get.offAllNamed(AppRoutes.login);
        }
      } finally {
        _redirectingToLogin = false;
      }
    });
  }

  void showSuccess(String message) {
    Get.snackbar(
      '',
      message,
      titleText: const SizedBox.shrink(),
      messageText: Text(
        message,
        style: const TextStyle(
          color: AppColors.success,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: const Icon(
        Icons.check_circle_rounded,
        color: AppColors.success,
        size: 22,
      ),
      backgroundColor: AppColors.successLight,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  void showError(String message) {
    if (isClosed) return;
    final text = UserFriendlyMessage.fromRaw(message);
    _showErrorSnackbar(text);
  }

  void _showErrorSnackbar(String text) {
    if (isClosed) return;
    Get.snackbar(
      '',
      text,
      titleText: const SizedBox.shrink(),
      messageText: Text(
        text,
        style: const TextStyle(
          color: AppColors.error,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: const Icon(Icons.error_rounded, color: AppColors.error, size: 22),
      backgroundColor: AppColors.errorLight,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      borderRadius: 12,
      duration: Duration(seconds: text.length > 60 ? 5 : 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      maxWidth: 420,
    );
  }

  void showInfo(String message) {
    Get.snackbar(
      '',
      message,
      titleText: const SizedBox.shrink(),
      messageText: Text(
        message,
        style: const TextStyle(
          color: AppColors.info,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: const Icon(Icons.info_rounded, color: AppColors.info, size: 22),
      backgroundColor: AppColors.infoLight,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }
}
