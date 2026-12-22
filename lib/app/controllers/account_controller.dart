import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/user_storage.dart';
import '../services/availability_service.dart';
import '../services/location_sync.dart';
import '../utils/app_utils.dart';
import '../../core/session/session_manager.dart';

class AccountController extends GetxController {
  AccountController({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  final name         = ''.obs;
  final phone        = ''.obs;
  final profilePhoto = ''.obs;
  final userType     = ''.obs;
  final experienceLevel = ''.obs;
  final isDeletingAccount = false.obs;
  final isProfileLoading = false.obs;
  final hasProfileError = false.obs;
  Future<void>? _profileRequest;
  final isAvailable = true.obs;
  final isAvailabilityUpdating = false.obs;
  final isPremium = false.obs;
  final premiumBadge = RxnString();
  final premiumPlanName = RxnString();
  final premiumExpiresAt = RxnString();

  final ApiService _apiService;

  @override
  void onInit() {
    super.onInit();
    _loadFromStorage();
    refreshProfile();
    _syncAvailability();
  }

  void _loadFromStorage() {
    final s = UserStorage();
    name.value         = s.displayName;
    phone.value        = s.displayMobile;
    profilePhoto.value = s.profilePhoto;
    userType.value     = s.userType;
    experienceLevel.value = s.experienceLevel;
    if (!isAvailabilityUpdating.value) {
      isAvailable.value = s.isAvailable;
    }
    final sub = s.subscription;
    isPremium.value = sub.isPremium;
    premiumBadge.value = sub.premiumBadge;
    premiumPlanName.value = sub.planName;
    premiumExpiresAt.value = sub.expiresAt;
  }

  void refreshFromStorage() => _loadFromStorage();

  Future<void> refreshProfile() {
    if (isClosed || !UserStorage().isLoggedIn) return Future<void>.value();
    return _profileRequest ??= _fetchProfile().whenComplete(() {
      _profileRequest = null;
    });
  }

  Future<void> _fetchProfile() async {
    final storage = UserStorage();
    final token = storage.token;
    final userId = storage.userId;
    final initialAvailability = storage.isAvailable;
    bool currentSession() =>
        !isClosed && storage.isLoggedIn &&
        storage.token == token && storage.userId == userId;

    isProfileLoading.value = true;
    hasProfileError.value = false;
    try {
      final response = await _apiService.getWithAuth(ApiConfig.profileEndpoint);
      if (!currentSession()) return;
      final data = response is Map && response['success'] == true
          ? response['data']
          : null;
      if (data is Map) {
        final savedAvailability = storage.isAvailable;
        final keepAvailability = isAvailabilityUpdating.value ||
            savedAvailability != initialAvailability;
        LocationSync.mergeAuthOrProfileResponse(Map<dynamic, dynamic>.from(data));
        if (keepAvailability) storage.updateIsAvailable(savedAvailability);
        refreshFromStorage();
      } else {
        hasProfileError.value = true;
      }
    } catch (_) {
      if (currentSession()) hasProfileError.value = true;
    } finally {
      if (!isClosed) isProfileLoading.value = false;
    }
  }

  Future<void> _syncAvailability() async {
    if (!UserStorage().isLoggedIn) return;
    final value = await AvailabilityService.fetch();
    if (!isAvailabilityUpdating.value) {
      isAvailable.value = value;
    }
  }

  Future<void> toggleAvailability(bool value) async {
    if (isAvailabilityUpdating.value || !UserStorage().isLoggedIn) return;
    final previous = isAvailable.value;
    isAvailable.value = value;
    isAvailabilityUpdating.value = true;
    try {
      final updated = await AvailabilityService.update(value);
      isAvailable.value = updated;
      AppUtils.showSuccess(updated
          ? 'availability_now_on'.tr
          : 'availability_now_off'.tr);
    } catch (e) {
      isAvailable.value = previous;
      final err = e.toString();
      if (err.contains('Unauthorized')) return;
      if (err.contains('No internet')) {
        AppUtils.showError('no_internet'.tr);
      } else {
        AppUtils.showError(
          err == 'something_went_wrong' || err == 'invalid_server_response'
              ? 'availability_update_failed'.tr
              : err);
      }
    } finally {
      isAvailabilityUpdating.value = false;
    }
  }

  void logout() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'log_out'.tr,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'logout_confirm'.tr,
          style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: Get.back,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDDDDDD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text('cancel'.tr,
                      style: const TextStyle(
                          color: Color(0xFF666666),
                          fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    UserStorage().clear();
                    SessionManager.logoutUser();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text('log_out'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  void deleteAccount() {
    if (isDeletingAccount.value) return;

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'delete_account_menu'.tr,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'delete_account_confirm'.tr,
          style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: Get.back,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDDDDDD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text('cancel'.tr,
                      style: const TextStyle(
                          color: Color(0xFF666666),
                          fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    _performDeleteAccount();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text('delete_action'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }

  Future<void> _performDeleteAccount() async {
    if (isDeletingAccount.value) return;
    isDeletingAccount.value = true;
    AppUtils.showLoadingDialog(message: 'deleting_account'.tr);

    try {
      final response = await _apiService.postWithAuth(
        ApiConfig.profileDeleteEndpoint,
      );

      AppUtils.closeDialog();

      if (response != null && response['success'] == true) {
        final message = (response['message'] ?? 'delete_account_success'.tr)
            .toString();
        AppUtils.showSuccess(AppUtils.sanitizeErrorMessage(
          message,
          fallbackKey: 'delete_account_success',
        ));
        UserStorage().clear();
        SessionManager.logoutUser();
        return;
      }

      AppUtils.showError(AppUtils.apiErrorMessage(
        response,
        fallbackKey: 'delete_account_failed',
      ));
    } catch (e) {
      AppUtils.closeDialog();
      AppUtils.showError(AppUtils.sanitizeErrorMessage(
        e.toString(),
        fallbackKey: 'delete_account_failed',
      ));
    } finally {
      isDeletingAccount.value = false;
    }
  }
}
