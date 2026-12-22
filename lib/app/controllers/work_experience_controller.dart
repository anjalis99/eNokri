import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/experience_level_model.dart';
import '../data/experience_model.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';

class WorkExperienceController extends GetxController {
  final RxList<ExperienceModel> experiences = <ExperienceModel>[].obs;
  final RxBool isPageLoading = false.obs;
  final RxBool isFormLoading = false.obs;
  final RxBool isSkipping = false.obs;
  final RxString pageError = ''.obs;
  final RxString experienceLevel = ''.obs;
  final RxBool skipsWorkExperience = false.obs;

  bool get isFresher =>
      skipsWorkExperience.value ||
      experienceLevel.value == ExperienceLevelData.fresher;

  // Form fields
  final RxString formCompany = ''.obs;
  final RxString formJobTitle = ''.obs;
  final RxString formStartedAt = ''.obs;
  final RxBool formIsCurrent = true.obs;
  final RxString formEndedAt = ''.obs;
  final RxString formResponsibility = ''.obs;

  // Inline validation errors
  final RxString companyError = ''.obs;
  final RxString jobTitleError = ''.obs;
  final RxString startedAtError = ''.obs;
  final RxString endedAtError = ''.obs;
  final RxString responsibilityError = ''.obs;

  final companyFieldKey = GlobalKey();
  final jobTitleFieldKey = GlobalKey();
  final startedAtFieldKey = GlobalKey();
  final endedAtFieldKey = GlobalKey();
  final responsibilityFieldKey = GlobalKey();

  final companyFocus = FocusNode();
  final jobTitleFocus = FocusNode();
  final responsibilityFocus = FocusNode();

  // Which experience is being edited (null = adding new)
  final Rx<ExperienceModel?> editingExperience = Rx<ExperienceModel?>(null);

  final ApiService _apiService = ApiService();

  final RxBool requestOpenForm = false.obs;

  @override
  void onInit() {
    super.onInit();
    experienceLevel.value = UserStorage().experienceLevel;
    skipsWorkExperience.value = UserStorage().isFresher;
    fetchExperiences();
  }

  Future<void> _loadExperienceLevel() async {
    try {
      final res = await _apiService.getWithAuth(
        ApiConfig.jobPreferencesEndpoint,
      );
      final data = res is Map ? res['data'] : null;
      final levelData = ExperienceLevelData.fromResponseData(data);
      if (levelData?.experienceLevel != null) {
        experienceLevel.value = levelData!.experienceLevel!;
        UserStorage().updateExperienceLevel(levelData.experienceLevel!);
      }
      if (levelData != null) {
        skipsWorkExperience.value = levelData.skipsWorkExperience ||
            levelData.isFresher;
      }
    } catch (_) {
      skipsWorkExperience.value = UserStorage().isFresher;
      experienceLevel.value = UserStorage().experienceLevel;
    }
  }

  // ── Fetch list ────────────────────────────────────────────────────────────

  Future<void> fetchExperiences() async {
    isPageLoading.value = true;
    pageError.value = '';
    try {
      await _loadExperienceLevel();
      if (isFresher) {
        experiences.clear();
        isPageLoading.value = false;
        return;
      }

      final response = await _apiService.getWithAuth(
        ApiConfig.workExperiencesEndpoint,
      );
      isPageLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        final list = data['work_experiences'] as List? ?? [];
        experiences.value = list
            .map((e) => ExperienceModel.fromJson(e))
            .toList();
        if (ProfileCompletionFlow.isActive && experiences.isEmpty) {
          requestOpenForm.value = true;
        }
      } else {
        pageError.value =
            (response?['message'] ?? 'experience_load_failed'.tr).toString();
        if (ProfileCompletionFlow.isActive) {
          requestOpenForm.value = true;
        }
      }
    } catch (e) {
      isPageLoading.value = false;
      pageError.value = 'experience_load_failed'.tr;
      if (ProfileCompletionFlow.isActive) {
        requestOpenForm.value = true;
      }
    }
  }

  Future<void> continueAsFresher() async {
    if (!isFresher) return;
    isSkipping.value = true;
    try {
      final handled = await ProfileCompletionFlow.completeCurrentSection(
        Routes.workExperience,
      );
      if (!handled && Get.key.currentState?.canPop() == true) {
        Get.back();
      }
    } finally {
      isSkipping.value = false;
    }
  }

  // ── Form helpers ──────────────────────────────────────────────────────────

  void clearForm() {
    formCompany.value = '';
    formJobTitle.value = '';
    formStartedAt.value = '';
    formIsCurrent.value = true;
    formEndedAt.value = '';
    formResponsibility.value = '';
    editingExperience.value = null;
    _clearErrors();
  }

  /// Show red borders on empty required fields (profile completion wizard).
  void highlightEmptyFieldsForFlow() {
    if (!ProfileCompletionFlow.isActive) return;
    companyError.value = 'company_name_required'.tr;
    jobTitleError.value = 'job_title_required'.tr;
    startedAtError.value = 'start_date_required'.tr;
    responsibilityError.value = 'responsibility_required'.tr;
  }

  void startEdit(ExperienceModel exp) {
    editingExperience.value = exp;
    formCompany.value = exp.companyName;
    formJobTitle.value = exp.jobTitle;
    formStartedAt.value = exp.startedAt;
    formIsCurrent.value = exp.isCurrent;
    formEndedAt.value = exp.endedAt ?? '';
    formResponsibility.value = exp.responsibility;
    _clearErrors();
  }

  // ── Validate ──────────────────────────────────────────────────────────────

  void _clearErrors() {
    companyError.value = '';
    jobTitleError.value = '';
    startedAtError.value = '';
    endedAtError.value = '';
    responsibilityError.value = '';
  }

  bool _validate() {
    _clearErrors();
    String? firstError;

    final company = formCompany.value.trim();
    if (company.isEmpty) {
      companyError.value = 'company_name_required'.tr;
      firstError ??= 'company';
    } else if (company.length < 2) {
      companyError.value = 'min_2_chars'.tr;
      firstError ??= 'company';
    } else if (company.length > 100) {
      companyError.value = 'max_100_chars'.tr;
      firstError ??= 'company';
    }

    final title = formJobTitle.value.trim();
    if (title.isEmpty) {
      jobTitleError.value = 'job_title_required'.tr;
      firstError ??= 'job_title';
    } else if (title.length < 2) {
      jobTitleError.value = 'min_2_chars'.tr;
      firstError ??= 'job_title';
    } else if (title.length > 100) {
      jobTitleError.value = 'max_100_chars'.tr;
      firstError ??= 'job_title';
    }

    if (formStartedAt.value.trim().isEmpty) {
      startedAtError.value = 'start_date_required'.tr;
      firstError ??= 'started_at';
    }

    if (!formIsCurrent.value) {
      if (formEndedAt.value.trim().isEmpty) {
        endedAtError.value = 'end_date_required'.tr;
        firstError ??= 'ended_at';
      } else if (formStartedAt.value.trim().isNotEmpty) {
        final start = DateTime.tryParse(formStartedAt.value.trim());
        final end = DateTime.tryParse(formEndedAt.value.trim());
        if (start != null && end != null && !end.isAfter(start)) {
          endedAtError.value = 'end_date_after_start'.tr;
          firstError ??= 'ended_at';
        }
      }
    }

    final resp = formResponsibility.value.trim();
    if (resp.isEmpty) {
      responsibilityError.value = 'responsibility_required'.tr;
      firstError ??= 'responsibility';
    } else if (resp.length > 500) {
      responsibilityError.value = 'max_500_chars'.tr;
      firstError ??= 'responsibility';
    }

    if (firstError != null) {
      _goToField(firstError);
      return false;
    }
    return true;
  }

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'company': companyFieldKey,
      'job_title': jobTitleFieldKey,
      'started_at': startedAtFieldKey,
      'ended_at': endedAtFieldKey,
      'responsibility': responsibilityFieldKey,
    };
    final focusMap = <String, FocusNode>{
      'company': companyFocus,
      'job_title': jobTitleFocus,
      'responsibility': responsibilityFocus,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FormFocusHelper.goTo(key: map[id], focusNode: focusMap[id]);
    });
  }

  /// API expects both [job_title] and [designation] (same value).
  Map<String, dynamic> _experiencePayload() {
    final title = formJobTitle.value.trim();
    final body = <String, dynamic>{
      'company_name': formCompany.value.trim(),
      'job_title': title,
      // Backend validation key — keep in sync with job title.
      'designation': title,
      'started_at': formStartedAt.value.trim(),
      'is_current': formIsCurrent.value,
      'responsibility': formResponsibility.value.trim(),
    };
    if (!formIsCurrent.value && formEndedAt.value.trim().isNotEmpty) {
      body['ended_at'] = formEndedAt.value.trim();
    }
    return body;
  }

  // ── Add or Update ─────────────────────────────────────────────────────────

  Future<void> addOrUpdateExperience() async {
    if (isFresher) {
      AppUtils.showWarning('fresher_cannot_add_experience'.tr);
      return;
    }
    if (!_validate()) return;

    if (editingExperience.value != null) {
      await _updateExperience(editingExperience.value!.id);
    } else {
      await _addExperience();
    }
  }

  Future<void> _addExperience() async {
    isFormLoading.value = true;
    try {
      final body = _experiencePayload();
      final response = await _apiService.postWithAuth(
        ApiConfig.workExperiencesEndpoint,
        body: body,
      );
      isFormLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        final expJson = data['work_experience'] as Map?;
        if (expJson != null) {
          experiences.add(
            ExperienceModel.fromJson(Map<String, dynamic>.from(expJson)),
          );
        }
        Get.back(); // close form sheet
        if (experiences.isNotEmpty) {
          await ProfileCompletionFlow.completeCurrentSection(
            Routes.workExperience,
          );
        }
        AppUtils.showSuccess(
          (response['message'] ?? 'experience_added'.tr).toString(),
        );
      } else {
        AppUtils.showError(
          (response?['message'] ?? 'experience_add_failed'.tr).toString(),
        );
      }
    } catch (e) {
      isFormLoading.value = false;
      AppUtils.showError('something_went_wrong'.tr);
    }
  }

  Future<void> _updateExperience(int id) async {
    isFormLoading.value = true;
    try {
      final body = _experiencePayload();
      final response = await _apiService.postWithAuth(
        ApiConfig.workExperienceUpdateEndpoint(id),
        body: body,
      );
      isFormLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        final expJson = data['work_experience'] as Map?;
        if (expJson != null) {
          final updated = ExperienceModel.fromJson(
            Map<String, dynamic>.from(expJson),
          );
          final idx = experiences.indexWhere((e) => e.id == id);
          if (idx != -1) experiences[idx] = updated;
        }
        Get.back(); // close form sheet
        if (experiences.isNotEmpty) {
          await ProfileCompletionFlow.completeCurrentSection(
            Routes.workExperience,
          );
        }
        AppUtils.showSuccess(
          (response['message'] ?? 'experience_updated'.tr).toString(),
        );
      } else {
        AppUtils.showError(
          (response?['message'] ?? 'experience_update_failed'.tr).toString(),
        );
      }
    } catch (e) {
      isFormLoading.value = false;
      AppUtils.showError('something_went_wrong'.tr);
    }
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  void confirmDelete(int id) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'delete_experience_title'.tr,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'delete_experience_msg'.tr,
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
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    'cancel'.tr,
                    style: const TextStyle(
                      color: Color(0xFF666666),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    _deleteExperience(id);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    elevation: 0,
                  ),
                  child: Text(
                    'remove'.tr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _deleteExperience(int id) async {
    try {
      final response = await _apiService.deleteWithAuth(
        ApiConfig.workExperienceDeleteEndpoint(id),
      );

      if (response != null && response is Map && response['success'] == true) {
        experiences.removeWhere((e) => e.id == id);
        AppUtils.showSuccess(
          (response['message'] ?? 'experience_removed'.tr).toString(),
        );
      } else {
        AppUtils.showError(
          (response?['message'] ?? 'experience_delete_failed'.tr).toString(),
        );
      }
    } catch (e) {
      AppUtils.showError('something_went_wrong'.tr);
    }
  }

  @override
  void onClose() {
    companyFocus.dispose();
    jobTitleFocus.dispose();
    responsibilityFocus.dispose();
    super.onClose();
  }
}
