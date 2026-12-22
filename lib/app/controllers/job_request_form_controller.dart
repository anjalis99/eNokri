import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/job_category_model.dart';
import '../data/job_request_repository.dart';
import '../data/location_models.dart';
import '../data/user_storage.dart';
import '../services/profile_gate.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';
import 'home_controller.dart';
import 'my_job_requests_controller.dart';

class JobRequestFormController extends GetxController {
  JobRequestFormController({
    ApiService? apiService,
    JobRequestRepository? repository,
  }) : _apiService = apiService ?? ApiService(),
       _repository = repository ?? JobRequestRepository(apiService: apiService);
  final fullNameController = TextEditingController();
  final mobileController = TextEditingController();
  final dobController = TextEditingController();
  final descriptionController = TextEditingController();

  final categoryFieldKey = GlobalKey();
  final subcategoryFieldKey = GlobalKey();
  final locationFieldKey = GlobalKey();
  final fullNameFieldKey = GlobalKey();
  final mobileFieldKey = GlobalKey();
  final dobFieldKey = GlobalKey();
  final resumeFieldKey = GlobalKey();
  final descriptionFieldKey = GlobalKey();

  final fullNameFocus = FocusNode();
  final mobileFocus = FocusNode();
  final descriptionFocus = FocusNode();

  final isSubmitting = false.obs;
  final isLoadingCategories = false.obs;
  final isLoadingResume = false.obs;
  final isInitializing = true.obs;
  final isLoadingLocation = false.obs;

  final fullNameError = ''.obs;
  final mobileError = ''.obs;
  final dobError = ''.obs;
  final descriptionError = ''.obs;
  final parentCategoryError = ''.obs;
  final subcategoryError = ''.obs;
  final resumeError = ''.obs;
  final locationError = ''.obs;

  final savedResumeUrl = ''.obs;
  final pickedResumePath = ''.obs;
  final pickedResumeFileName = ''.obs;

  final RxList<JobCategory> parentCategories = <JobCategory>[].obs;
  final categoriesEmptyHint = ''.obs;

  final Rx<JobCategory?> selectedParentCategory = Rx<JobCategory?>(null);
  final Rx<SubcategoryModel?> selectedSubcategory = Rx<SubcategoryModel?>(null);

  int _backgroundCityId = 0;
  int _backgroundLocalityId = 0;
  String _backgroundLocalityType = '';

  DateTime? _selectedDob;

  final ApiService _apiService;
  final JobRequestRepository _repository;

  bool get isEducated =>
      UserStorage().userType.toLowerCase() == 'educated';

  String get savedResumeFileName {
    final url = savedResumeUrl.value;
    if (url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    final segments = uri?.pathSegments ?? [];
    return segments.isNotEmpty ? segments.last : 'resume.pdf';
  }

  String get displayResumeName {
    if (pickedResumeFileName.value.isNotEmpty) {
      return pickedResumeFileName.value;
    }
    if (savedResumeUrl.value.isNotEmpty) {
      return savedResumeFileName;
    }
    return '';
  }

  bool get hasResume =>
      pickedResumePath.value.isNotEmpty || savedResumeUrl.value.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _prefillFromStorage();
    _initializeForm();
  }

  Future<void> _initializeForm() async {
    isInitializing.value = true;
    try {
      await Future.wait([
        _loadProfileLocation(),
        _loadCategories(),
        _loadSavedResume(),
      ]);
    } finally {
      isInitializing.value = false;
    }
  }

  void _prefillFromStorage() {
    final storage = UserStorage();
    fullNameController.text = storage.fullName;
    mobileController.text = storage.mobileDigits;
    final storedDob = storage.displayDob;
    if (storedDob.isNotEmpty) {
      dobController.text = storedDob;
      try {
        _selectedDob = DateFormat('dd/MM/yyyy').parse(storedDob);
      } catch (_) {}
    }
  }

  Future<void> _loadProfileLocation() async {
    isLoadingLocation.value = true;
    locationError.value = '';
    try {
      final response = await _apiService.getWithAuth(ApiConfig.profileEndpoint);
      if (response != null && response['success'] == true) {
        final user = response['data']?['user'] as Map? ?? {};
        if (response['data'] is Map) {
          UserStorage().saveUser(Map<dynamic, dynamic>.from(response['data'] as Map));
        } else {
          UserStorage().saveUser({'user': user});
        }

        final localityMap =
            user['locality'] is Map ? user['locality'] as Map : null;
        _backgroundCityId = UserStorage().cityId;
        _backgroundLocalityId = UserStorage().localityId;
        _backgroundLocalityType =
            localityMap?['type']?.toString().trim() ??
                UserStorage().localityType;
      } else {
        _backgroundCityId = UserStorage().cityId;
        _backgroundLocalityId = UserStorage().localityId;
        _backgroundLocalityType = UserStorage().localityType;
      }

      if (_backgroundLocalityType.isEmpty && _backgroundLocalityId > 0) {
        await _resolveLocalityType();
      }
    } catch (_) {
      _backgroundCityId = UserStorage().cityId;
      _backgroundLocalityId = UserStorage().localityId;
      if (_backgroundLocalityId > 0) {
        await _resolveLocalityType();
      }
    } finally {
      isLoadingLocation.value = false;
    }
  }

  Future<void> _resolveLocalityType() async {
    if (_backgroundCityId <= 0 || _backgroundLocalityId <= 0) return;
    try {
      final localities = await LocationApi.fetchLocalities(
        _apiService,
        _backgroundCityId,
      );
      final match = localities.firstWhereOrNull(
        (item) => item.id == _backgroundLocalityId,
      );
      if (match != null && match.type.isNotEmpty) {
        _backgroundLocalityType = match.type;
      } else if (_backgroundLocalityType.isEmpty) {
        _backgroundLocalityType = 'tehsil';
      }
    } catch (_) {
      if (_backgroundLocalityType.isEmpty) {
        _backgroundLocalityType = 'tehsil';
      }
    }
  }

  Future<void> _loadSavedResume() async {
    if (!isEducated) return;
    isLoadingResume.value = true;
    try {
      final response = await _apiService.getWithAuth(
        ApiConfig.jobPreferencesEndpoint,
      );
      if (response != null && response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>? ?? {};
        savedResumeUrl.value = (data['resume'] as String?) ?? '';
      }
    } catch (_) {
    } finally {
      isLoadingResume.value = false;
    }
  }

  Future<void> pickResume() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      pickedResumePath.value = result.files.single.path!;
      pickedResumeFileName.value = result.files.single.name;
      resumeError.value = '';
    }
  }

  Future<void> _loadCategories() async {
    if (isClosed || isLoadingCategories.value) return;
    isLoadingCategories.value = true;
    categoriesEmptyHint.value = '';
    try {
      final catalog = await _repository.fetchCategories();
      if (isClosed) return;
      if (catalog.isNotEmpty) {
        parentCategories.assignAll(catalog);
        final parentId = selectedJobCategoryId;
        final childId = selectedSubcategoryId;
        selectedParentCategory.value = catalog.firstWhereOrNull(
          (category) => category.id == parentId,
        );
        selectedSubcategory.value = subcategories.firstWhereOrNull(
          (child) => child.id == childId,
        );
      }
    } catch (error) {
      debugPrint('[JobRequest] Category catalog failed: ${error.runtimeType}');
    } finally {
      if (!isClosed) {
        if (parentCategories.isEmpty) {
          categoriesEmptyHint.value = AppUtils.tr('categories_api_empty');
        }
        isLoadingCategories.value = false;
      }
    }
  }

  Future<void> reloadCategories() => _loadCategories();

  void onParentCategorySelected(JobCategory category) {
    if (selectedJobCategoryId != category.id) {
      selectedSubcategory.value = null;
    }
    selectedParentCategory.value = category;
    parentCategoryError.value = '';
    subcategoryError.value = '';
  }

  void onSubcategorySelected(SubcategoryModel subcategory) {
    final selected = subcategories.firstWhereOrNull(
      (child) => child.id == subcategory.id,
    );
    if (selected == null) return;
    selectedSubcategory.value = selected;
    subcategoryError.value = '';
  }

  List<SubcategoryModel> get subcategories =>
      selectedParentCategory.value?.subcategories ?? const [];

  bool get needsSubcategory => subcategories.isNotEmpty;

  int? get selectedJobCategoryId => selectedParentCategory.value?.id;

  int? get selectedSubcategoryId => selectedSubcategory.value?.id;

  Future<void> pickDob(BuildContext context) async {
    DateTime initial = DateTime(1995, 1, 1);
    if (_selectedDob != null) {
      initial = _selectedDob!;
    } else if (dobController.text.isNotEmpty) {
      try {
        initial = DateFormat('dd/MM/yyyy').parse(dobController.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null && !isClosed) {
      _selectedDob = picked;
      dobController.text = DateFormat('dd/MM/yyyy').format(picked);
      dobError.value = '';
    }
  }

  Future<bool> _ensureProfileComplete() async {
    return ProfileGate.ensureCanProceed(
      descriptionKey: 'complete_profile_for_job_request_desc',
    );
  }

  Future<void> submit() async {
    if (isSubmitting.value || isClosed) return;
    isSubmitting.value = true;
    Directory? tempResumeDir;
    try {
      if (!await _ensureProfileComplete() || isClosed || !_validate()) return;
      String dobForApi = '';
      try {
        if (_selectedDob != null) {
          dobForApi = DateFormat('yyyy-MM-dd').format(_selectedDob!);
        } else if (dobController.text.isNotEmpty) {
          final parsed = DateFormat('dd/MM/yyyy').parse(dobController.text);
          dobForApi = DateFormat('yyyy-MM-dd').format(parsed);
        }
      } catch (_) {}

      final subcategoryId = selectedSubcategoryId;
      final fields = <String, String>{
        'job_category_id': selectedJobCategoryId!.toString(),
        if (subcategoryId != null)
          'subcategory_id': subcategoryId.toString(),
        'city_id': _backgroundCityId.toString(),
        'locality_type': _backgroundLocalityType,
        'locality_id': _backgroundLocalityId.toString(),
        'full_name': fullNameController.text.trim(),
        'mobile': mobileController.text.trim(),
        'date_of_birth': dobForApi,
      };
      final description = descriptionController.text.trim();
      if (description.isNotEmpty) {
        fields['description'] = description;
      }

      var effectiveResumePath = pickedResumePath.value;
      if (isEducated && effectiveResumePath.isEmpty && savedResumeUrl.value.isNotEmpty) {
        final cache = await getTemporaryDirectory();
        tempResumeDir = await cache.createTemp('job_request_resume_');
        final file = File('${tempResumeDir.path}/resume.pdf');
        if (!await _downloadResume(savedResumeUrl.value, file)) {
          if (!isClosed) AppUtils.showError(AppUtils.tr('resume_required'));
          return;
        }
        effectiveResumePath = file.path;
      }
      if (isClosed) return;

      final response = await _repository.submitRequirement(
        fields,
        filePath: isEducated && effectiveResumePath.isNotEmpty
            ? effectiveResumePath
            : null,
        fileFieldName: 'resume',
      );

      if (isClosed) return;
      if (response['success'] == true) {
        _onSubmitSuccess();
      } else {
        AppUtils.showError(AppUtils.apiErrorMessage(response));
      }
    } catch (e) {
      if (!isClosed) AppUtils.showError(AppUtils.sanitizeErrorMessage(e.toString()));
    } finally {
      if (tempResumeDir != null) {
        try {
          await tempResumeDir.delete(recursive: true);
        } on FileSystemException {
          // The OS can reclaim cache files if immediate cleanup fails.
        }
      }
      if (!isClosed) isSubmitting.value = false;
    }
  }

  void _onSubmitSuccess() {
    Get.back(result: true);

    // Refresh list; form close already returns user to Home.
    if (Get.isRegistered<MyJobRequestsController>()) {
      Get.find<MyJobRequestsController>().fetchRequests();
    }

    Future.delayed(const Duration(milliseconds: 200), () {
      AppUtils.showSuccess(
        AppUtils.tr('job_request_submitted'),
        title: AppUtils.tr('common.success'),
      );
    });
  }

  Future<bool> _downloadResume(String url, File file) async {
    final uri = Uri.tryParse(AppUtils.resolveMediaUrl(url));
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    final api = Uri.parse(ApiConfig().baseUrl);
    final user = UserStorage();
    final client = http.Client();
    try {
      final response = await client.get(
        uri,
        headers: {
          'Accept': 'application/pdf, application/octet-stream',
          if (uri.origin == api.origin && user.token.isNotEmpty)
            'Authorization': '${user.tokenType} ${user.token}',
        },
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) return false;
      await file.writeAsBytes(response.bodyBytes);
      return true;
    } finally {
      client.close();
    }
  }

  bool _validate() {
    fullNameError.value = '';
    mobileError.value = '';
    dobError.value = '';
    descriptionError.value = '';
    parentCategoryError.value = '';
    subcategoryError.value = '';
    resumeError.value = '';
    locationError.value = '';

    String? firstError;

    if (selectedParentCategory.value == null) {
      parentCategoryError.value = AppUtils.tr('please_select_category');
      firstError ??= 'category';
    } else if (needsSubcategory && selectedSubcategoryId == null) {
      subcategoryError.value = AppUtils.tr('please_select_subcategory');
      firstError ??= 'subcategory';
    }

    if (descriptionController.text.trim().isNotEmpty &&
        descriptionController.text.trim().length < 10) {
      descriptionError.value = AppUtils.tr('description_too_short');
      firstError ??= 'description';
    }

    if (fullNameController.text.trim().length < 2) {
      fullNameError.value = AppUtils.tr('full_name_min');
      firstError ??= 'full_name';
    }

    final mobile = mobileController.text.trim();
    if (mobile.length != 10 || int.tryParse(mobile) == null) {
      mobileError.value = AppUtils.tr('invalid_mobile');
      firstError ??= 'mobile';
    }

    if (dobController.text.isEmpty) {
      dobError.value = AppUtils.tr('please_select_dob');
      firstError ??= 'dob';
    }

    if (isEducated && !hasResume) {
      resumeError.value = AppUtils.tr('resume_required');
      firstError ??= 'resume';
    }

    if (_backgroundCityId <= 0 ||
        _backgroundLocalityId <= 0 ||
        _backgroundLocalityType.isEmpty) {
      locationError.value = AppUtils.tr('profile_location_missing');
      firstError ??= 'location';
    }

    if (firstError != null) {
      _goToField(firstError);
      return false;
    }
    return true;
  }

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'category': categoryFieldKey,
      'subcategory': subcategoryFieldKey,
      'location': locationFieldKey,
      'full_name': fullNameFieldKey,
      'mobile': mobileFieldKey,
      'dob': dobFieldKey,
      'resume': resumeFieldKey,
      'description': descriptionFieldKey,
    };
    final focusMap = <String, FocusNode>{
      'full_name': fullNameFocus,
      'mobile': mobileFocus,
      'description': descriptionFocus,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FormFocusHelper.goTo(key: map[id], focusNode: focusMap[id]);
    });
  }

  @override
  void onClose() {
    AppUtils.hideKeyboard();
    fullNameFocus.unfocus();
    mobileFocus.unfocus();
    descriptionFocus.unfocus();
    Future<void>.delayed(const Duration(milliseconds: 80), AppUtils.hideKeyboard);
    Future<void>.delayed(
      const Duration(milliseconds: 220),
      AppUtils.hideKeyboard,
    );
    try {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().onJobRequestFormClosed();
      }
    } catch (_) {}
    fullNameFocus.dispose();
    mobileFocus.dispose();
    descriptionFocus.dispose();
    fullNameController.dispose();
    mobileController.dispose();
    dobController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}
