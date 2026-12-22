import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/certification_model.dart';
import '../data/education_type_change_model.dart';
import '../data/user_storage.dart';
import '../services/education_type_change_helper.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';
import '../routes/app_pages.dart';
import 'account_controller.dart';
import 'home_controller.dart';

class EducationController extends GetxController {
  static const List<String> qualifications = [
    '10th',
    '12th',
    'Diploma',
    'ITI',
    'Graduation',
    'Post Graduation',
    'PhD',
    'Other',
  ];

  // ── Page state ──────────────────────────────────────────────────────────────
  final RxBool isPageLoading = false.obs;
  final RxString pageError = ''.obs;

  // ── Current saved education data ────────────────────────────────────────────
  final RxString savedQualification = ''.obs;
  final RxString savedCourseName = ''.obs;
  final RxString savedUniversity = ''.obs;
  final RxString savedPassingYear = ''.obs;

  // Saved certifications from profile
  final RxList<CertificationModel> savedCertifications =
      <CertificationModel>[].obs;

  // ── All available certifications (from /certifications API) ─────────────────
  final RxList<CertificationModel> allCertifications =
      <CertificationModel>[].obs;

  // ── Form state ───────────────────────────────────────────────────────────────
  final RxString formQualification = ''.obs;
  final RxString formCourseName = ''.obs;
  final RxString formUniversity = ''.obs;
  final RxString formPassingYear = ''.obs;

  final qualificationFieldKey = GlobalKey();
  final courseNameFieldKey = GlobalKey();
  final universityFieldKey = GlobalKey();
  final passingYearFieldKey = GlobalKey();

  final courseNameFocus = FocusNode();
  final universityFocus = FocusNode();

  final qualificationError = ''.obs;
  final courseNameError = ''.obs;
  final universityError = ''.obs;
  final passingYearError = ''.obs;

  /// View listens — open edit sheet once when arriving from profile wizard.
  final RxBool requestOpenForm = false.obs;

  // Selected certification IDs on form
  final RxList<int> selectedCertIds = <int>[].obs;

  // Local document files picked by user: certId → local file path
  final RxMap<int, String> pickedDocuments = <int, String>{}.obs;

  // Existing document URLs from API (for already-uploaded docs): certId → url
  final RxMap<int, String> existingDocUrls = <int, String>{}.obs;

  // ── Save button state ────────────────────────────────────────────────────────
  final RxBool isFormLoading = false.obs;
  final RxBool isSwitchingUserType = false.obs;
  final Rxn<EducationTypeChange> educationTypeChange =
      Rxn<EducationTypeChange>();
  final RxString userType = ''.obs;

  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();

  // Whether we have any saved data (controls button label Save vs Update)
  bool get hasExisting => savedQualification.value.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    userType.value = UserStorage().userType;
    _loadBoth();
  }

  Future<void> _loadBoth() async {
    isPageLoading.value = true;
    pageError.value = '';
    try {
      await Future.wait([_fetchCertifications(), _fetchEducation()]);
    } finally {
      isPageLoading.value = false;
      _highlightMissingIfInCompletionFlow();
    }
  }

  void _highlightMissingIfInCompletionFlow() {
    if (!ProfileCompletionFlow.isActive) return;
    prefillForm();
    final hinted =
        ProfileCompletionFlow.missingFieldsForRoute(Routes.education);
    final target = hinted.isNotEmpty
        ? hinted.toSet()
        : <String>{
            if (formQualification.value.trim().isEmpty) 'highest_qualification',
            if (formCourseName.value.trim().isEmpty) 'course_name',
            if (formUniversity.value.trim().isEmpty) 'university_board',
            if (formPassingYear.value.trim().isEmpty) 'passing_year',
          };

    qualificationError.value = '';
    courseNameError.value = '';
    universityError.value = '';
    passingYearError.value = '';

    String? first;
    if (target.contains('highest_qualification') &&
        formQualification.value.trim().isEmpty) {
      qualificationError.value = 'qualification_required'.tr;
      first ??= 'qualification';
    }
    if (target.contains('course_name') &&
        formCourseName.value.trim().isEmpty) {
      courseNameError.value = 'course_name_required'.tr;
      first ??= 'course_name';
    }
    if (target.contains('university_board') &&
        formUniversity.value.trim().isEmpty) {
      universityError.value = 'university_required'.tr;
      first ??= 'university';
    }
    if (target.contains('passing_year') &&
        formPassingYear.value.trim().isEmpty) {
      passingYearError.value = 'passing_year_required'.tr;
      first ??= 'passing_year';
    }

    requestOpenForm.value = true;
    if (first != null) {
      Future.delayed(const Duration(milliseconds: 350), () => _goToField(first!));
    }
  }

  // ── Fetch all certifications ─────────────────────────────────────────────────

  Future<void> _fetchCertifications() async {
    try {
      final response =
          await _apiService.getWithAuth(ApiConfig.certificationsEndpoint);
      if (response != null && response['success'] == true) {
        final list =
            (response['data']['certifications'] as List? ?? []);
        allCertifications.value = list
            .map((e) =>
                CertificationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
  }

  // ── Fetch saved education ────────────────────────────────────────────────────

  Future<void> _fetchEducation() async {
    try {
      final response =
          await _apiService.getWithAuth(ApiConfig.educationEndpoint);
      if (response != null && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        educationTypeChange.value =
            EducationTypeChange.fromResponseData(data);
        if (educationTypeChange.value?.current.isNotEmpty == true) {
          userType.value = educationTypeChange.value!.current;
        } else {
          userType.value = UserStorage().userType;
        }

        savedQualification.value =
            data['highest_qualification']?.toString() ?? '';
        savedCourseName.value = data['course_name']?.toString() ?? '';
        savedUniversity.value = data['university']?.toString() ?? '';
        savedPassingYear.value = data['passing_year']?.toString() ?? '';

        final certList = data['certifications'] as List? ?? [];
        savedCertifications.value = certList
            .map((e) =>
                CertificationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        // Pre-fill form from saved data
        prefillForm();
      }
    } catch (_) {}
  }

  Future<void> switchUserType(String targetType) async {
    final change = educationTypeChange.value;
    if (change == null || isSwitchingUserType.value) return;

    isSwitchingUserType.value = true;
    try {
      final ok = await EducationTypeChangeHelper.confirmAndSwitch(
        api: _apiService,
        change: change,
        targetType: targetType,
        onUpdated: (updated) => educationTypeChange.value = updated,
      );
      if (ok) {
        userType.value = UserStorage().userType;
        try {
          Get.find<AccountController>().refreshFromStorage();
        } catch (_) {}
        try {
          Get.find<HomeController>().fetchProfileCompletion();
        } catch (_) {}
        // Switched to uneducated → education screen no longer applies
        if (UserStorage().userType.toLowerCase() == 'uneducated') {
          Get.back();
          return;
        }
        await _fetchEducation();
      }
    } finally {
      isSwitchingUserType.value = false;
    }
  }

  void prefillForm() {
    formQualification.value = savedQualification.value;
    formCourseName.value = savedCourseName.value;
    formUniversity.value = savedUniversity.value;
    formPassingYear.value = savedPassingYear.value;

    selectedCertIds.value =
        savedCertifications.map((c) => c.id).toList();
    existingDocUrls.value = {
      for (final c in savedCertifications)
        if (c.documentUrl != null && c.documentUrl!.isNotEmpty)
          c.id: c.documentUrl!
    };
    pickedDocuments.clear();
    qualificationError.value = '';
    courseNameError.value = '';
    universityError.value = '';
    passingYearError.value = '';
  }

  Future<void> retry() => _loadBoth();

  // ── Toggle certification selection ───────────────────────────────────────────

  void toggleCertification(int certId) {
    if (selectedCertIds.contains(certId)) {
      selectedCertIds.remove(certId);
      pickedDocuments.remove(certId);
      existingDocUrls.remove(certId);
    } else {
      selectedCertIds.add(certId);
    }
  }

  void removeCertification(int certId) {
    selectedCertIds.remove(certId);
    pickedDocuments.remove(certId);
    existingDocUrls.remove(certId);
  }

  // ── Pick document for a certification ────────────────────────────────────────

  Future<void> pickDocument(int certId, ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (file != null) {
        pickedDocuments[certId] = file.path;
      }
    } catch (e) {
      AppUtils.showError('could_not_pick_image'.tr);
    }
  }

  void showPickerDialog(int certId) {
    Get.dialog(
      AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'select_source'.tr,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actionsPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Get.back();
                    pickDocument(certId, ImageSource.camera);
                  },
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text('camera'.tr),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Get.back();
                    pickDocument(certId, ImageSource.gallery);
                  },
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text('gallery'.tr),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Pick passing year ────────────────────────────────────────────────────────

  Future<void> pickYear(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          DateTime(int.tryParse(formPassingYear.value) ?? now.year),
      firstDate: DateTime(1980),
      lastDate: DateTime(now.year + 5),
      initialDatePickerMode: DatePickerMode.year,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
              const ColorScheme.light(primary: Color(0xFF3D5AFE)),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      formPassingYear.value = picked.year.toString();
      passingYearError.value = '';
    }
  }

  // ── Validate ─────────────────────────────────────────────────────────────────

  bool _validate() {
    qualificationError.value = '';
    courseNameError.value = '';
    universityError.value = '';
    passingYearError.value = '';

    String? first;
    if (formQualification.value.trim().isEmpty) {
      qualificationError.value = 'qualification_required'.tr;
      first ??= 'qualification';
    }
    if (formCourseName.value.trim().isEmpty) {
      courseNameError.value = 'course_name_required'.tr;
      first ??= 'course_name';
    }
    if (formUniversity.value.trim().isEmpty) {
      universityError.value = 'university_required'.tr;
      first ??= 'university';
    }
    if (formPassingYear.value.trim().isEmpty) {
      passingYearError.value = 'passing_year_required'.tr;
      first ??= 'passing_year';
    }
    if (first != null) {
      _goToField(first);
      return false;
    }
    return true;
  }

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'qualification': qualificationFieldKey,
      'course_name': courseNameFieldKey,
      'university': universityFieldKey,
      'passing_year': passingYearFieldKey,
    };
    final focusMap = <String, FocusNode>{
      'course_name': courseNameFocus,
      'university': universityFocus,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FormFocusHelper.goTo(key: map[id], focusNode: focusMap[id]);
    });
  }

  // ── Save / Update ─────────────────────────────────────────────────────────────

  Future<void> saveChanges() async {
    if (!_validate()) return;
    isFormLoading.value = true;
    try {
      final fields = <String, String>{
        'highest_qualification': formQualification.value.trim(),
        'course_name': formCourseName.value.trim(),
        'university': formUniversity.value.trim(),
        'passing_year': formPassingYear.value.trim(),
      };

      // Build list fields: certification_ids[]
      final listFields = <String, List<String>>{};
      if (selectedCertIds.isNotEmpty) {
        listFields['certification_ids[]'] =
            selectedCertIds.map((id) => id.toString()).toList();
      }

      // Build file map: certification_documents[certId] → path
      final fileMap = <String, String>{};
      for (final entry in pickedDocuments.entries) {
        fileMap['certification_documents[${entry.key}]'] = entry.value;
      }

      final response =
          await _apiService.postMultipartFlexibleAuth(
        ApiConfig.educationUpdateEndpoint,
        fields: fields,
        listFields: listFields,
        files: fileMap,
      );
      isFormLoading.value = false;

      if (response != null && response['success'] == true) {
        // Update saved state from response
        final userData = response['data']?['user'] as Map? ?? {};
        savedQualification.value =
            userData['highest_qualification']?.toString() ?? formQualification.value;
        savedCourseName.value =
            userData['course_name']?.toString() ?? formCourseName.value;
        savedUniversity.value =
            userData['university']?.toString() ?? formUniversity.value;
        savedPassingYear.value =
            userData['passing_year']?.toString() ?? formPassingYear.value;

        final certList = userData['certifications'] as List? ?? [];
        savedCertifications.value = certList
            .map((e) => CertificationModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
        prefillForm();

        Get.back(); // close form sheet
        await ProfileCompletionFlow.completeCurrentSection(Routes.education);
        AppUtils.showSuccess(
            (response['message'] ?? 'education_saved'.tr).toString());
      } else {
        AppUtils.showError(
            (response?['message'] ?? 'education_save_failed'.tr).toString());
      }
    } catch (e) {
      isFormLoading.value = false;
      AppUtils.showError('something_went_wrong'.tr);
    }
  }

  @override
  void onClose() {
    courseNameFocus.dispose();
    universityFocus.dispose();
    super.onClose();
  }
}

