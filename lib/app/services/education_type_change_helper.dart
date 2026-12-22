import 'package:get/get.dart';

import '../controllers/account_controller.dart';
import '../controllers/home_controller.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/education_type_change_model.dart';
import '../data/user_storage.dart';
import '../utils/app_utils.dart';

/// Shared helper for Educated ↔ Uneducated switch via profile APIs.
class EducationTypeChangeHelper {
  EducationTypeChangeHelper._();

  static Future<bool> confirmAndSwitch({
    required ApiService api,
    required EducationTypeChange change,
    required String targetType,
    void Function(EducationTypeChange? updated)? onUpdated,
  }) async {
    final target = targetType.trim().toLowerCase();
    if (!change.canSwitchTo(target)) {
      AppUtils.showWarning(
        target == 'uneducated'
            ? 'switch_uneducated_blocked'.tr.replaceAll('@type', 'uneducated'.tr)
            : 'switch_not_allowed'.tr,
      );
      return false;
    }

    final prompt = change.prompt;
    final title = EducationTypeChange.localizedSwitchTitle(target);
    // Prefer API Hindi/English body only when it matches app language cleanly;
    // otherwise use app translations (fixes English stuck on Hindi mode).
    final apiConfirm = prompt?.localizedConfirm.trim() ?? '';
    final message = apiConfirm.isNotEmpty && _apiTextMatchesLocale(apiConfirm)
        ? apiConfirm
        : EducationTypeChange.localizedSwitchConfirm(target);
    final confirmLabel = EducationTypeChange.localizedSwitchAction(target);

    final confirmed = await AppUtils.showConfirmDialog(
      title: title,
      message: message,
      confirmText: confirmLabel,
      cancelText: 'cancel'.tr,
    );
    if (!confirmed) return false;

    return switchUserType(
      api: api,
      targetType: target,
      onUpdated: onUpdated,
    );
  }

  static Future<bool> switchUserType({
    required ApiService api,
    required String targetType,
    void Function(EducationTypeChange? updated)? onUpdated,
  }) async {
    final target = targetType.trim().toLowerCase();
    try {
      dynamic response = await api.postWithAuth(
        ApiConfig.profileUpdateEndpoint,
        body: {'user_type': target},
      );

      if (!_isSuccess(response) && !_isBusinessRuleReject(response)) {
        response = await api.postWithAuth(
          ApiConfig.educationUpdateEndpoint,
          body: {'user_type': target},
        );
      }

      if (_isSuccess(response)) {
        final data = response['data'];
        if (data is Map) {
          onUpdated?.call(EducationTypeChange.fromResponseData(data));
          UserStorage().saveUser(Map<dynamic, dynamic>.from(data));
        } else {
          UserStorage().updateUserType(target);
        }

        try {
          Get.find<AccountController>().refreshFromStorage();
        } catch (_) {}
        try {
          final home = Get.find<HomeController>();
          home.refreshFromStorage();
          home.fetchProfileCompletion();
        } catch (_) {}

        final successMsg = response['message']?.toString().trim();
        AppUtils.showSuccess(
          (successMsg != null &&
                  successMsg.isNotEmpty &&
                  successMsg.toLowerCase() != 'null')
              ? successMsg
              : 'user_type_updated'.tr,
        );
        return true;
      }

      final err = AppUtils.apiErrorMessage(
        response,
        fallbackKey: 'server_error_try_later',
      );
      AppUtils.showError(err);
      return false;
    } catch (e) {
      AppUtils.showError(
        AppUtils.sanitizeErrorMessage(
          e.toString(),
          fallbackKey: 'server_error_try_later',
        ),
      );
      return false;
    }
  }

  static bool _isSuccess(dynamic response) =>
      response is Map && response['success'] == true;

  /// Heuristic: API Hinglish/English body should not override Hindi UI.
  static bool _apiTextMatchesLocale(String text) {
    final preferHi = Get.locale?.languageCode == 'hi';
    final hasDevanagari = RegExp(r'[\u0900-\u097F]').hasMatch(text);
    if (preferHi) return hasDevanagari;
    return !hasDevanagari;
  }

  /// 422 / rule failures (e.g. complete educated → uneducated) — do not retry.
  static bool _isBusinessRuleReject(dynamic response) {
    if (response is! Map) return false;
    if (response['success'] == true) return false;
    final msg = (response['message'] ?? '').toString();
    // Server crash / missing method etc. — allow fallback endpoint retry.
    if (AppUtils.isTechnicalErrorMessage(msg)) return false;
    if (response['errors'] != null) return true;
    final lower = msg.toLowerCase();
    return lower.contains('not allowed') ||
        lower.contains('cannot switch') ||
        lower.contains('cannot change') ||
        lower.contains('switch is not allowed') ||
        lower.contains('422');
  }
}
