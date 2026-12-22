import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../utils/app_utils.dart';
import 'profile_completion_service.dart';

/// Chains incomplete profile sections after "Update Now" so the user is not
/// returned to the gate popup after every single section save.
class ProfileCompletionFlow {
  ProfileCompletionFlow._();

  static final List<String> _queue = [];
  static bool _active = false;
  static bool _reopenApplyOnDone = false;
  static Map<String, List<String>> _missingFieldsBySection = {};

  /// Job Detail listens — after profile wizard finishes, refresh resume (no Apply sheet).
  static final RxBool reopenApplySheet = false.obs;

  static bool get isActive => _active && _queue.isNotEmpty;

  /// Missing field keys for the section currently at the front of the queue.
  static List<String> missingFieldsForRoute(String route) {
    for (final entry in _missingFieldsBySection.entries) {
      if (ProfileCompletionResult.routeForSection(entry.key) == route) {
        return List<String>.from(entry.value);
      }
    }
    return const [];
  }

  /// API apply / job-request messages like:
  /// "Complete your profile before applying (95% done). Pending: Basic Details (Profile photo)."
  static bool isIncompleteProfileMessage(String message) {
    final t = message.trim().toLowerCase();
    if (t.isEmpty) return false;
    return t.contains('complete your profile') ||
        t.contains('complete profile before') ||
        t.contains('profile before applying') ||
        t.contains('profile before submit') ||
        (t.contains('pending:') &&
            (t.contains('basic details') ||
                t.contains('profile photo') ||
                t.contains('education') ||
                t.contains('skill') ||
                t.contains('experience') ||
                t.contains('preference')));
  }

  /// Map API "Pending: ..." text to section keys used by [start].
  static List<String> sectionKeysFromMessage(String message) {
    final lower = message.toLowerCase();
    final keys = <String>[];

    final needsPersonal = lower.contains('basic details') ||
        lower.contains('profile photo') ||
        lower.contains('personal information') ||
        lower.contains('personal info');
    if (needsPersonal) keys.add('personal_information_menu');

    if (lower.contains('education')) keys.add('education_menu');
    if (lower.contains('skill')) keys.add('skills_menu');
    // Job prefs before work experience (level is chosen in prefs).
    if (lower.contains('job preference') ||
        lower.contains('preferences') ||
        (lower.contains('resume') && !needsPersonal)) {
      keys.add('job_preferences_menu');
    }
    final isFresher = UserStorage().isFresher;
    if (!isFresher &&
        (lower.contains('work experience') ||
            RegExp(r'\bwork\s*exp').hasMatch(lower) ||
            lower.contains('experience'))) {
      keys.add('work_experience_menu');
    }

    if (keys.isEmpty) {
      keys.add('personal_information_menu');
    }
    return keys;
  }

  /// Close apply sheet if open, then open the pending profile section(s).
  static void navigateFromIncompleteMessage(String message) {
    AppUtils.closeDialog();
    try {
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }
    } catch (_) {}

    final keys = sectionKeysFromMessage(message);
    Future.delayed(const Duration(milliseconds: 150), () {
      AppUtils.closeDialog();
      start(keys, reopenApplyOnDone: true);
    });
  }

  /// Start multi-step update from missing section keys (API / gate order).
  static void start(
    List<String> missingSectionKeys, {
    Map<String, List<String>> missingFieldsBySection = const {},
    bool reopenApplyOnDone = false,
  }) {
    AppUtils.closeDialog();
    final routes = <String>[];
    final skipWorkExp = UserStorage().isFresher;
    for (final key in missingSectionKeys) {
      if (skipWorkExp && key == 'work_experience_menu') continue;
      final route = ProfileCompletionResult.routeForSection(key);
      if (route == null || route == Routes.account) continue;
      if (!routes.contains(route)) routes.add(route);
    }
    if (routes.isEmpty) {
      cancel();
      return;
    }
    _queue
      ..clear()
      ..addAll(routes);
    _missingFieldsBySection = {
      for (final e in missingFieldsBySection.entries)
        if (e.value.isNotEmpty) e.key: List<String>.from(e.value),
    };
    _active = true;
    _reopenApplyOnDone = reopenApplyOnDone;
    Get.toNamed(routes.first);
  }

  /// After Job Preferences saved as Experienced — go fill Work Experience,
  /// then return toward Apply / Job Detail when [returnToApply] is true.
  static Future<void> continueToWorkExperienceAfterPrefs({
    bool returnToApply = false,
  }) async {
    final needs = await _needsWorkExperience();
    if (!needs) {
      if (returnToApply) {
        _finishToJobDetail();
      }
      return;
    }
    _queue
      ..clear()
      ..add(Routes.workExperience);
    _active = true;
    _reopenApplyOnDone = returnToApply;
    await Get.offNamed(Routes.workExperience);
  }

  static void cancel() {
    _active = false;
    _reopenApplyOnDone = false;
    _queue.clear();
    _missingFieldsBySection.clear();
  }

  /// AppBar / chevron back — leave the wizard and return to the previous screen.
  static void handleBack() {
    cancel();
    AppUtils.closeDialog();
    AppUtils.safeBack();
  }

  /// Call after a section was saved successfully.
  ///
  /// Returns `true` if navigation was handled by the flow (caller must not
  /// pop the section page again). Returns `false` when not in a flow.
  ///
  /// Call only after any bottom sheet has already been closed.
  static Future<bool> completeCurrentSection(String route) async {
    AppUtils.closeDialog();
    if (!_active) return false;

    // Only continue if this is the section the wizard is currently on.
    // (System back / Account menu edits must not jump the queue.)
    if (_queue.isEmpty || _queue.first != route) {
      cancel();
      return false;
    }
    _queue.removeAt(0);

    // After Job Preferences: Fresher skips work exp; Experienced must fill it.
    if (route == Routes.jobPreferences) {
      if (UserStorage().isFresher) {
        _queue.removeWhere((r) => r == Routes.workExperience);
      } else if (UserStorage().isExperienced) {
        final needs = await _needsWorkExperience();
        _queue.removeWhere((r) => r == Routes.workExperience);
        if (needs) {
          _queue.insert(0, Routes.workExperience);
        }
      }
    }

    _refreshHomeCompletion();

    if (_queue.isEmpty) {
      _finishToJobDetail();
      return true;
    }

    await Get.offNamed(_queue.first);
    return true;
  }

  static void _finishToJobDetail() {
    final shouldReturn = _reopenApplyOnDone;
    _active = false;
    _reopenApplyOnDone = false;
    _missingFieldsBySection.clear();
    if (Get.key.currentState?.canPop() == true) {
      Get.back();
    }
    if (shouldReturn) {
      Future.delayed(const Duration(milliseconds: 280), () {
        AppUtils.closeDialog();
        try {
          if (Get.isBottomSheetOpen == true) {
            Get.back();
          }
        } catch (_) {}
        reopenApplySheet.value = true;
      });
    }
  }

  static Future<bool> _needsWorkExperience() async {
    if (UserStorage().isFresher) return false;
    if (!UserStorage().isExperienced &&
        UserStorage().experienceLevel.isEmpty) {
      return true;
    }
    try {
      final res = await ApiService().getWithAuth(
        ApiConfig.workExperiencesEndpoint,
      );
      if (res is! Map || res['success'] != true) return true;
      final data = res['data'] as Map? ?? {};
      final list = data['work_experiences'] as List? ?? [];
      return list.isEmpty;
    } catch (_) {
      return true;
    }
  }

  static void _refreshHomeCompletion() {
    try {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchProfileCompletion();
      }
    } catch (_) {}
  }
}
