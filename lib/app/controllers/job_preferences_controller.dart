import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/experience_level_model.dart';
import '../data/job_preferences_model.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';
import 'account_controller.dart';

class JobPreferencesController extends GetxController {
  static const List<String> jobTypes = ['Full Time', 'Part Time'];

  // ── Page state ──────────────────────────────────────────────────────────────
  final RxBool isPageLoading = false.obs;
  final RxString pageError = ''.obs;

  // ── Saved data from API ─────────────────────────────────────────────────────
  final RxString savedExpYears = ''.obs;
  final RxString savedExpSalary = ''.obs;
  final RxString savedJobType = ''.obs;
  final RxString savedLocation = ''.obs;
  final RxString savedBio = ''.obs;
  final RxString savedResumeUrl = ''.obs;
  final RxString savedExperienceLevel = ''.obs;

  // ── Form state ───────────────────────────────────────────────────────────────
  final RxString formExpYears = ''.obs;
  final RxString formExpSalary = ''.obs;
  final RxString formJobType = ''.obs;
  final RxString formLocation = ''.obs;
  final RxString formBio = ''.obs;
  final RxString formExperienceLevel = ''.obs;
  final RxString pickedResumePath = ''.obs;
  final RxString pickedResumeFileName = ''.obs;

  final RxList<ExperienceLevelOption> experienceLevelOptions =
      <ExperienceLevelOption>[].obs;
  final Rxn<ExperienceLevelPrompt> experienceLevelPrompt =
      Rxn<ExperienceLevelPrompt>();

  final expYearsFieldKey = GlobalKey();
  final expSalaryFieldKey = GlobalKey();
  final jobTypeFieldKey = GlobalKey();
  final locationFieldKey = GlobalKey();
  final resumeFieldKey = GlobalKey();
  final bioFieldKey = GlobalKey();
  final experienceLevelFieldKey = GlobalKey();

  final expYearsFocus = FocusNode();
  final expSalaryFocus = FocusNode();
  final locationFocus = FocusNode();
  final bioFocus = FocusNode();

  final experienceLevelError = ''.obs;
  final expYearsError = ''.obs;
  final expSalaryError = ''.obs;
  final jobTypeError = ''.obs;
  final locationError = ''.obs;
  final resumeError = ''.obs;
  final bioError = ''.obs;

  /// View listens — open edit sheet once when arriving from profile wizard.
  final RxBool requestOpenForm = false.obs;

  // ── Button state ─────────────────────────────────────────────────────────────
  final RxBool isFormLoading = false.obs;
  final RxBool isRemovingResume = false.obs;

  final ApiService _apiService = ApiService();

  bool get isFresher =>
      formExperienceLevel.value == ExperienceLevelData.fresher ||
      savedExperienceLevel.value == ExperienceLevelData.fresher;

  bool get hasExisting =>
      savedJobType.value.isNotEmpty ||
      savedLocation.value.isNotEmpty ||
      savedBio.value.isNotEmpty ||
      savedExpSalary.value.isNotEmpty ||
      savedResumeUrl.value.isNotEmpty ||
      (savedExpYears.value.isNotEmpty &&
          savedExpYears.value != '0' &&
          savedExperienceLevel.value != ExperienceLevelData.fresher);

  String get experienceLevelTitle => 'experience_level_title'.tr;

  String get fresherConfirmMessage => 'experience_level_fresher_confirm'.tr;

  @override
  void onInit() {
    super.onInit();
    experienceLevelOptions.assignAll(ExperienceLevelData.defaultOptions);
    experienceLevelPrompt.value = ExperienceLevelData.defaultPrompt;
    final stored = UserStorage().experienceLevel;
    if (stored.isNotEmpty) {
      savedExperienceLevel.value = stored;
      formExperienceLevel.value = stored;
    }
    loadPreferences();
  }

  // ── Load saved job preferences ────────────────────────────────────────────
  Future<void> loadPreferences() async {
    isPageLoading.value = true;
    pageError.value = '';
    try {
      final res = await _apiService.getWithAuth(
        ApiConfig.jobPreferencesEndpoint,
      );
      final data = res['data'] as Map<String, dynamic>;
      final model = JobPreferencesModel.fromJson(data);
      _applyModel(model);
    } catch (e) {
      pageError.value = e.toString();
    } finally {
      isPageLoading.value = false;
      _highlightMissingIfInCompletionFlow();
    }
  }

  void _highlightMissingIfInCompletionFlow() {
    if (!ProfileCompletionFlow.isActive) return;
    prefillForm();
    final hinted =
        ProfileCompletionFlow.missingFieldsForRoute(Routes.jobPreferences);
    final fresher =
        formExperienceLevel.value == ExperienceLevelData.fresher;
    final target = hinted.isNotEmpty
        ? hinted.toSet()
        : <String>{
            if (formExperienceLevel.value.trim().isEmpty)
              'experience_level_label',
            if (!fresher &&
                (formExpYears.value.trim().isEmpty ||
                    (int.tryParse(formExpYears.value.trim()) ?? 0) < 1))
              'experience_years_label',
            if (formExpSalary.value.trim().isEmpty) 'expected_salary_label',
            if (formJobType.value.isEmpty) 'preferred_job_type',
            if (formLocation.value.trim().isEmpty) 'preferred_location',
            if (savedResumeUrl.value.isEmpty &&
                pickedResumePath.value.isEmpty)
              'resume',
            if (formBio.value.trim().isEmpty) 'bio',
          };

    _clearFieldErrors();

    String? first;
    if (target.contains('experience_level_label') &&
        formExperienceLevel.value.trim().isEmpty) {
      experienceLevelError.value = 'please_select_experience_level'.tr;
      first ??= 'experience_level';
    }
    if (target.contains('experience_years_label') &&
        !fresher &&
        (formExpYears.value.trim().isEmpty ||
            (int.tryParse(formExpYears.value.trim()) ?? 0) < 1)) {
      expYearsError.value = 'experience_years_required'.tr;
      first ??= 'exp_years';
    }
    if (target.contains('expected_salary_label') &&
        formExpSalary.value.trim().isEmpty) {
      expSalaryError.value = 'expected_salary_required'.tr;
      first ??= 'exp_salary';
    }
    if (target.contains('preferred_job_type') && formJobType.value.isEmpty) {
      jobTypeError.value = 'job_type_required'.tr;
      first ??= 'job_type';
    }
    if (target.contains('preferred_location') &&
        formLocation.value.trim().isEmpty) {
      locationError.value = 'preferred_location_required'.tr;
      first ??= 'location';
    }
    if (target.contains('resume') &&
        savedResumeUrl.value.isEmpty &&
        pickedResumePath.value.isEmpty) {
      resumeError.value = 'resume_required'.tr;
      first ??= 'resume';
    }
    if (target.contains('bio') && formBio.value.trim().isEmpty) {
      bioError.value = 'bio_required'.tr;
      first ??= 'bio';
    }

    requestOpenForm.value = true;
    if (first != null) {
      Future.delayed(const Duration(milliseconds: 350), () => _goToField(first!));
    }
  }

  void _clearFieldErrors() {
    experienceLevelError.value = '';
    expYearsError.value = '';
    expSalaryError.value = '';
    jobTypeError.value = '';
    locationError.value = '';
    resumeError.value = '';
    bioError.value = '';
  }

  void _applyModel(JobPreferencesModel m) {
    savedExpYears.value = m.experienceYears != null
        ? m.experienceYears.toString()
        : '';
    savedExpSalary.value = m.expectedSalary != null
        ? m.expectedSalary.toString()
        : '';
    savedJobType.value = m.preferredJobType ?? '';
    savedLocation.value = m.preferredLocation ?? '';
    savedBio.value = m.bio ?? '';
    savedResumeUrl.value = m.resume ?? '';
    savedExperienceLevel.value = m.experienceLevel ?? '';
    if (m.experienceLevelOptions.isNotEmpty) {
      experienceLevelOptions.assignAll(m.experienceLevelOptions);
    }
    if (m.experienceLevelPrompt != null) {
      experienceLevelPrompt.value = m.experienceLevelPrompt;
    }
    if (m.experienceLevel != null && m.experienceLevel!.isNotEmpty) {
      UserStorage().updateExperienceLevel(m.experienceLevel!);
      _syncAccountExperienceLevel(m.experienceLevel!);
    }
  }

  void _syncAccountExperienceLevel(String level) {
    try {
      if (Get.isRegistered<AccountController>()) {
        Get.find<AccountController>().experienceLevel.value = level;
      }
    } catch (_) {}
  }

  // ── Pre-fill form from saved data ─────────────────────────────────────────
  void prefillForm() {
    formExpYears.value = savedExpYears.value;
    formExpSalary.value = savedExpSalary.value;
    formJobType.value = savedJobType.value;
    formLocation.value = savedLocation.value;
    formBio.value = savedBio.value;
    formExperienceLevel.value = savedExperienceLevel.value.isNotEmpty
        ? savedExperienceLevel.value
        : UserStorage().experienceLevel;
    pickedResumePath.value = '';
    pickedResumeFileName.value = '';
    _clearFieldErrors();
  }

  Future<void> selectExperienceLevel(String level) async {
    final next = level.trim().toLowerCase();
    if (next.isEmpty || formExperienceLevel.value == next) return;

    final switchingToFresher =
        next == ExperienceLevelData.fresher &&
        formExperienceLevel.value == ExperienceLevelData.experienced &&
        (savedExpYears.value.isNotEmpty && savedExpYears.value != '0' ||
            savedExperienceLevel.value == ExperienceLevelData.experienced);

    if (switchingToFresher) {
      final confirmed = await Get.dialog<bool>(
            AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'experience_level_title'.tr,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Text(
                fresherConfirmMessage,
                style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(result: false),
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
                        onPressed: () => Get.back(result: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2456AE),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                        ),
                        child: Text(
                          'yes'.tr,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed) return;
      formExpYears.value = '0';
    }

    formExperienceLevel.value = next;
    experienceLevelError.value = '';
    if (next == ExperienceLevelData.fresher) {
      formExpYears.value = '0';
      expYearsError.value = '';
    }
  }

  // ── Resume picker (PDF only) ──────────────────────────────────────────────
  Future<void> pickResumePdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        pickedResumePath.value = result.files.single.path!;
        pickedResumeFileName.value = result.files.single.name;
        resumeError.value = '';
      }
    } catch (e) {
      AppUtils.showError('pdf_pick_failed'.tr);
    }
  }

  // ── Open resume URL ────────────────────────────────────────────────────────
  Future<void> openResume(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      AppUtils.showError('could_not_open_resume'.tr);
    }
  }

  // ── Remove resume ─────────────────────────────────────────────────────────
  Future<void> confirmRemoveResume() async {
    Get.defaultDialog(
      title: 'remove_resume_title'.tr,
      middleText: 'remove_resume_msg'.tr,
      textConfirm: 'remove_resume'.tr,
      textCancel: 'cancel'.tr,
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () {
        Get.back();
        _removeResume();
      },
    );
  }

  Future<void> _removeResume() async {
    isRemovingResume.value = true;
    try {
      await _apiService.deleteWithAuth(
        ApiConfig.jobPreferencesResumeDeleteEndpoint,
      );
      savedResumeUrl.value = '';
      AppUtils.showSuccess('resume_removed'.tr);
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isRemovingResume.value = false;
    }
  }

  // ── Save / Update ─────────────────────────────────────────────────────────
  Future<void> saveChanges() async {
    _clearFieldErrors();
    String? first;

    if (formExperienceLevel.value.trim().isEmpty) {
      experienceLevelError.value = 'please_select_experience_level'.tr;
      first ??= 'experience_level';
    }

    final fresher =
        formExperienceLevel.value == ExperienceLevelData.fresher;
    if (!fresher) {
      final yearsText = formExpYears.value.trim();
      final years = int.tryParse(yearsText) ?? 0;
      if (yearsText.isEmpty || years < 1) {
        expYearsError.value = 'experience_years_required'.tr;
        first ??= 'exp_years';
      }
    }

    if (formExpSalary.value.trim().isEmpty) {
      expSalaryError.value = 'expected_salary_required'.tr;
      first ??= 'exp_salary';
    }
    if (formJobType.value.isEmpty) {
      jobTypeError.value = 'job_type_required'.tr;
      first ??= 'job_type';
    }
    if (formLocation.value.trim().isEmpty) {
      locationError.value = 'preferred_location_required'.tr;
      first ??= 'location';
    }
    if (savedResumeUrl.value.isEmpty && pickedResumePath.value.isEmpty) {
      resumeError.value = 'resume_required'.tr;
      first ??= 'resume';
    }
    if (formBio.value.trim().isEmpty) {
      bioError.value = 'bio_required'.tr;
      first ??= 'bio';
    }

    if (first != null) {
      _goToField(first);
      return;
    }

    isFormLoading.value = true;
    try {
      final fields = <String, String>{
        'experience_level': formExperienceLevel.value.trim(),
        'experience_years': fresher ? '0' : formExpYears.value.trim(),
        'expected_salary': formExpSalary.value.trim(),
        'preferred_job_type': formJobType.value,
        'preferred_location': formLocation.value.trim(),
        'bio': formBio.value.trim(),
      };

      final files = pickedResumePath.value.isNotEmpty
          ? {'resume': pickedResumePath.value}
          : null;

      final res = await _apiService.postMultipartFlexibleAuth(
        ApiConfig.jobPreferencesUpdateEndpoint,
        fields: fields,
        files: files,
      );

      if (res != null && res['success'] == true) {
        final data = res['data'];
        // API may return prefs under data.user, as data itself, or with no data.
        final Map userData = data is Map
            ? ((data['user'] as Map?) ?? data)
            : {};

        int? asInt(dynamic v) {
          if (v == null) return null;
          if (v is num) return v.toInt();
          return int.tryParse(v.toString());
        }

        final level = (userData['experience_level'] as String?)?.trim() ??
            formExperienceLevel.value;
        _applyModel(
          JobPreferencesModel(
            experienceYears: asInt(userData['experience_years']) ??
                (fresher ? 0 : int.tryParse(formExpYears.value.trim())),
            expectedSalary: asInt(userData['expected_salary']) ??
                int.tryParse(formExpSalary.value.trim()),
            preferredJobType: (userData['preferred_job_type'] as String?) ??
                formJobType.value,
            preferredLocation: (userData['preferred_location'] as String?) ??
                formLocation.value.trim(),
            bio: (userData['bio'] as String?) ?? formBio.value.trim(),
            resume:
                (userData['resume'] as String?) ?? savedResumeUrl.value,
            experienceLevel: level,
            experienceLevelOptions: experienceLevelOptions.toList(),
            experienceLevelPrompt: experienceLevelPrompt.value,
            requiresWorkExperience: level == ExperienceLevelData.experienced,
            skipsWorkExperience: level == ExperienceLevelData.fresher,
          ),
        );
        pickedResumePath.value = '';
        pickedResumeFileName.value = '';
        Get.back(); // close form sheet

        final handled = await ProfileCompletionFlow.completeCurrentSection(
          Routes.jobPreferences,
        );
        // Not in wizard: Experienced → Work Experience → (then Apply if needed)
        if (!handled && level == ExperienceLevelData.experienced) {
          await ProfileCompletionFlow.continueToWorkExperienceAfterPrefs(
            returnToApply: false,
          );
        }

        AppUtils.showSuccess(
          res['message']?.toString() ?? 'job_preferences_saved'.tr,
        );
      } else {
        AppUtils.showError(
          (res?['message'] ?? 'something_went_wrong'.tr).toString(),
        );
      }
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isFormLoading.value = false;
    }
  }

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'experience_level': experienceLevelFieldKey,
      'exp_years': expYearsFieldKey,
      'exp_salary': expSalaryFieldKey,
      'job_type': jobTypeFieldKey,
      'location': locationFieldKey,
      'resume': resumeFieldKey,
      'bio': bioFieldKey,
    };
    final focusMap = <String, FocusNode>{
      'exp_years': expYearsFocus,
      'exp_salary': expSalaryFocus,
      'location': locationFocus,
      'bio': bioFocus,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FormFocusHelper.goTo(key: map[id], focusNode: focusMap[id]);
    });
  }

  @override
  void onClose() {
    expYearsFocus.dispose();
    expSalaryFocus.dispose();
    locationFocus.dispose();
    bioFocus.dispose();
    super.onClose();
  }
}
