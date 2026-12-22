import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../models/job_model.dart';
import '../../network/api_exception.dart';
import '../../repositories/job_repository.dart';
import '../../widgets/city_locality_picker.dart';
import '../../routes/app_routes.dart';
import '../main/main_controller.dart';
import '../../localization/translation_keys.dart';
import '../../utils/form_focus_helper.dart';

class CreateJobController extends BaseController {
  CreateJobController({JobRepository? repository})
      : _repo = repository ?? JobRepository();

  final JobRepository _repo;

  // Form key
  final formKey = GlobalKey<FormState>();
  final categoryFieldKey = GlobalKey();
  final locationSectionKey = GlobalKey();

  // Text controllers
  final titleCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final qualificationCtrl = TextEditingController();
  final skillsCtrl = TextEditingController();
  final experienceCtrl = TextEditingController();
  final locationCtrl = TextEditingController();
  final openingsCtrl = TextEditingController(text: '1');
  final salaryMinCtrl = TextEditingController();
  final salaryMaxCtrl = TextEditingController();

  // Job type: full_time | part_time | contract
  final selectedJobType = 'full_time'.obs;

  // Salary range expand toggle
  final showSalaryFields = false.obs;

  // Date/time
  final selectedDate = Rxn<DateTime>();
  final selectedTime = Rxn<TimeOfDay>();

  // City + tehsil/village (same as register / profile)
  final locationPicker = CityLocalityPickerController();

  // Tracks whether the form has been submitted once (to show inline errors)
  final submitted = false.obs;

  // Target audience API: educated | uneducated | both
  // UI shows: Professional job | General job | both
  final selectedTargetUserType = 'both'.obs;

  // Job status for publishing
  final selectedStatus = 'active'.obs;
  String? _originalPostingStatus;

  String get originalPostingStatus => _originalPostingStatus ?? selectedStatus.value;
  bool get canSaveAsDraft => !isEditMode || originalPostingStatus == 'draft';

  void selectPostingStatus(String status) {
    if (status == 'draft' && !canSaveAsDraft) {
      showError(TKeys.publishedJobCannotBeDraft.tr);
      return;
    }
    _originalPostingStatus ??= selectedStatus.value;
    selectedStatus.value = status;
  }

  // Category from sheet / form dropdowns
  String? categoryLabel;
  int? catId;
  int? subCatId;

  final categories = <Map<String, dynamic>>[].obs;
  final isCategoriesLoading = false.obs;
  final selectedCategory = Rxn<Map<String, dynamic>>();
  final selectedSubcategory = Rxn<Map<String, dynamic>>();
  final categoryError = RxnString();
  final subcategoryError = RxnString();
  Future<void>? _categoriesLoadFuture;

  List<Map<String, dynamic>> get subcategories {
    final cat = selectedCategory.value;
    if (cat == null) return const [];
    final raw = cat['subcategories'] as List<dynamic>? ??
        cat['children'] as List<dynamic>? ??
        cat['sub_categories'] as List<dynamic>? ??
        const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  bool get hasSubcategories => subcategories.isNotEmpty;

  String? get selectedCategoryName =>
      selectedCategory.value?['name'] as String? ?? categoryLabel;

  String? get selectedSubcategoryName =>
      selectedSubcategory.value?['name'] as String?;

  // Edit mode
  bool isEditMode = false;
  String editJobId = '';
  int? _editCityId;
  String? _editCityName;
  int? _editLocalityId;
  String? _editLocalityType;
  String? _editLocalityName;
  final isPrefilling = false.obs;

  final titleFocus = FocusNode();
  final descriptionFocus = FocusNode();
  final skillsFocus = FocusNode();
  final experienceFocus = FocusNode();
  final salaryMinFocus = FocusNode();
  final salaryMaxFocus = FocusNode();
  final openingsFocus = FocusNode();
  final locationFocus = FocusNode();

  void unfocusAllFields() {
    final focused = FocusManager.instance.primaryFocus;
    if ([
      titleFocus,
      descriptionFocus,
      skillsFocus,
      experienceFocus,
      salaryMinFocus,
      salaryMaxFocus,
      openingsFocus,
      locationFocus,
    ].contains(focused)) {
      focused?.unfocus();
    }
  }

  @override
  void onInit() {
    super.onInit();
    // Default date/time
    selectedDate.value = DateTime.now().add(const Duration(days: 30));
    selectedTime.value = const TimeOfDay(hour: 11, minute: 0);
    _init();
  }

  Future<void> _init() async {
    final args = Get.arguments;
    String? editId;

    if (args is JobModel && args.id.isNotEmpty) {
      editId = args.id;
    } else if (args is String && args.isNotEmpty) {
      editId = args;
    } else if (args is Map<String, dynamic>) {
      if (_isJobMap(args)) {
        editId = (args['id'] ?? args['job_id'])?.toString().trim();
        catId = _toInt(args['job_category_id']) ?? _toInt(args['cat_id']);
        subCatId = _toInt(args['subcategory_id']) ?? _toInt(args['sub_cat_id']);
      } else {
        categoryLabel = args['category'] as String?;
        catId = _toInt(args['job_category_id']) ?? _toInt(args['cat_id']);
        subCatId =
            _toInt(args['subcategory_id']) ?? _toInt(args['sub_cat_id']);
      }
    }

    // Show the cached tree immediately so the form is usable on open.
    // A background refresh still picks up admin-added subcategories.
    final Future<void> categoriesFuture;
    if (JobRepository.hasCachedCategories) {
      categories.assignAll(JobRepository.cachedCategories);
      _syncCategorySelectionFromIds();
      categoriesFuture = loadCategories();
      unawaited(categoriesFuture);
    } else {
      categoriesFuture = loadCategories();
    }

    if (editId != null && editId.isNotEmpty) {
      isEditMode = true;
      editJobId = editId;
      selectedTargetUserType.value = '';
      selectedStatus.value = '';
      // Edit has no deadline controls. Leave absent deadlines unset.
      selectedDate.value = null;
      selectedTime.value = null;
      if (args is JobModel) {
        _prefillFromJobModel(args);
      } else if (args is Map<String, dynamic>) {
        _prefillFromMap(args);
      }
      _syncCategorySelectionFromIds();
      await _fetchAndPrefill(editId);
      if (isClosed) return;
      _syncCategorySelectionFromIds();
      await locationPicker.initialize(
        cityId: _editCityId,
        cityName: _editCityName,
        localityId: _editLocalityId,
        localityName: _editLocalityName,
      );
      // Safety net: only keep a saved locality_id if list match missed.
      // Never invent tehsil from free-text Job Location (e.g. "vijay nagar").
      if (locationPicker.selectedCity.value != null &&
          locationPicker.selectedLocality.value == null &&
          _editLocalityId != null) {
        locationPicker.selectedLocality.value = {
          'id': _editLocalityId,
          'name': (_editLocalityName != null &&
                  _editLocalityName!.trim().isNotEmpty)
              ? _editLocalityName!.trim()
              : 'Locality #$_editLocalityId',
          if (_editLocalityName != null &&
              _editLocalityName!.trim().isNotEmpty)
            'label': _editLocalityName!.trim(),
          'type': _editLocalityType ?? 'tehsil',
        };
      }
    }
    await categoriesFuture;
    if (!isClosed) _syncCategorySelectionFromIds();
  }

  Future<void> loadCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && categories.isNotEmpty) return;
    final pending = _categoriesLoadFuture;
    if (pending != null) return pending;

    final future = () async {
      final showLoader = categories.isEmpty;
      if (showLoader) isCategoriesLoading.value = true;
      try {
        final cats = await _repo.getCategories(forceRefresh: forceRefresh);
        if (isClosed) return;
        categories.assignAll(cats);
        _syncCategorySelectionFromIds();
      } catch (_) {
        // Keep the current list so an empty dropdown can be retried.
      } finally {
        if (showLoader && !isClosed) isCategoriesLoading.value = false;
      }
    }();

    _categoriesLoadFuture = future;
    try {
      await future;
    } finally {
      if (identical(_categoriesLoadFuture, future)) {
        _categoriesLoadFuture = null;
      }
    }
  }

  void selectCategory(Map<String, dynamic> category) {
    final normalized = JobRepository.normalizeCategoryTree(
      Map<String, dynamic>.from(category),
    );
    selectedCategory.value = normalized;
    selectedSubcategory.value = null;
    catId = _toInt(normalized['id']);
    subCatId = null;
    categoryLabel = normalized['name'] as String?;
    categoryError.value = null;
    subcategoryError.value = null;
  }

  void selectSubcategory(Map<String, dynamic> subcategory) {
    selectedSubcategory.value = subcategory;
    subCatId = _toInt(subcategory['id']);
    categoryLabel = subcategory['name'] as String? ??
        selectedCategory.value?['name'] as String?;
    subcategoryError.value = null;
  }

  void _syncCategorySelectionFromIds() {
    if (catId == null || categories.isEmpty) return;
    Map<String, dynamic>? matchedCat;
    for (final cat in categories) {
      if (_toInt(cat['id']) == catId) {
        matchedCat = cat;
        break;
      }
    }
    if (matchedCat == null) return;
    selectedCategory.value =
        JobRepository.normalizeCategoryTree(Map<String, dynamic>.from(matchedCat));
    categoryLabel ??= matchedCat['name'] as String?;

    if (subCatId == null) return;
    for (final sub in subcategories) {
      if (_toInt(sub['id']) == subCatId) {
        selectedSubcategory.value = sub;
        categoryLabel = sub['name'] as String? ?? categoryLabel;
        break;
      }
    }
  }

  static bool _isJobMap(Map<String, dynamic> args) =>
      args.containsKey('id') ||
      args.containsKey('job_id') ||
      args.containsKey('job_title') ||
      args.containsKey('title');

  // ─── Fetch full job from API then prefill (used when only ID is known) ──

  Future<void> _fetchAndPrefill(String jobId) async {
    isPrefilling.value = true;
    try {
      try {
        final details = await _repo.getJobDetails(jobId, perPage: 1);
        final job = details.data?['job'];
        if (details.success && job is Map<String, dynamic> && job.isNotEmpty) {
          _logSalaryApiResponse('GET /employer/jobs/{id}/details', job);
          final wasDraft = selectedStatus.value == 'draft';
          _prefillFromMap(job);
          _syncCategorySelectionFromIds();
          await _backfillEditFields(
            jobId,
            checkPostingStatus: (wasDraft && selectedStatus.value != 'draft') ||
                (_stringField(job['status']) == null &&
                    _stringField(job['job_state']) == null &&
                    !wasDraft),
          );
          return;
        }
      } catch (_) {
        // The simpler job endpoint can still provide the edit form data.
      }

      try {
        final result = await _repo.getJobDetail(jobId);
        if (result.success && result.data != null) {
          _prefillFromJobModel(result.data!);
          return;
        }
      } catch (_) {
        // Keep any model values passed by the jobs list.
      }

      final args = Get.arguments;
      if (args is Map<String, dynamic> && _isJobMap(args)) {
        _prefillFromMap(args);
      }
    } finally {
      if (!isClosed) isPrefilling.value = false;
    }
  }

  Future<void> _backfillEditFields(
    String jobId, {
    required bool checkPostingStatus,
  }) async {
    bool needsDetails() =>
        checkPostingStatus ||
        _editLocalityId == null ||
        (_editLocalityName?.trim().isEmpty ?? true) ||
        selectedTargetUserType.value.isEmpty ||
        subCatId == null;
    if (!needsDetails()) return;

    void applyFromJobModel(JobModel job) {
      catId ??= job.catId;
      if (job.catId == null || job.catId == catId) {
        subCatId ??= job.subCatId;
      }
      if (selectedTargetUserType.value.isEmpty && job.targetUserType != null) {
        selectedTargetUserType.value = job.targetUserType!;
      }
      _editLocalityId ??= job.localityId;
      _editLocalityType ??= job.localityType;
      if (_editLocalityName == null || _editLocalityName!.trim().isEmpty) {
        final name = job.localityName;
        if (name != null &&
            name.trim().isNotEmpty &&
            !_isSameLocationText(name, locationCtrl.text)) {
          _editLocalityName = name;
        }
      }
      _editCityId ??= job.cityId;
      _editCityName ??= job.city;
    }

    final args = Get.arguments;
    if (args is JobModel) {
      applyFromJobModel(args);
    }

    if (!needsDetails()) return;

    try {
      final result = await _repo.getJobDetail(jobId);
      if (result.success && result.data != null) {
        applyFromJobModel(result.data!);
        if (checkPostingStatus || selectedStatus.value.isEmpty) {
          _prefillPostingStatus(result.data!.postingStatus);
        }
      }
    } catch (_) {}
  }

  // ─── Pre-fill from JobModel (jobs list screen) ─────────────────────────

  void _prefillFromJobModel(JobModel job) {
    isEditMode = true;
    titleCtrl.text = job.title;
    descriptionCtrl.text = job.description ?? '';
    qualificationCtrl.text = job.qualification ?? '';
    skillsCtrl.text = job.requiredSkillsText ?? job.skills.join(', ');
    experienceCtrl.text = job.experience ?? '';
    locationCtrl.text = job.location ?? '';
    openingsCtrl.text = job.openings.toString();
    selectedJobType.value = _normalizeJobType(job.jobType);
    _editCityId = job.cityId;
    _editCityName = job.city;
    _editLocalityId = job.localityId;
    _editLocalityType = job.localityType;
    // Ignore locality name when it is just a copy of free-text job location.
    _editLocalityName = _isSameLocationText(job.localityName, job.location)
        ? null
        : job.localityName;
    catId = job.catId ?? catId;
    subCatId = job.subCatId ?? subCatId;
    categoryLabel = job.category ?? categoryLabel;
    selectedTargetUserType.value =
        job.targetUserType ?? selectedTargetUserType.value;
    _prefillPostingStatus(job.postingStatus);
    _applySalaryPrefill(
      job.salaryMin,
      job.salaryMax,
      job.salaryRange,
    );

    if (job.applicationDeadline != null) {
      selectedDate.value = DateTime.tryParse(job.applicationDeadline!);
    }
    if (job.applicationDeadlineTime != null) {
      selectedTime.value = _parseTime(job.applicationDeadlineTime!);
    }
  }

  void _logSalaryApiResponse(String endpoint, Map<String, dynamic> job) {
    developer.log(
      'Endpoint: $endpoint\n'
      'salary_min=${job['salary_min']} (${job['salary_min']?.runtimeType})\n'
      'salary_max=${job['salary_max']} (${job['salary_max']?.runtimeType})\n'
      'minimum_salary=${job['minimum_salary']}\n'
      'maximum_salary=${job['maximum_salary']}\n'
      'salary_range=${job['salary_range']}\n'
      'salary_display=${job['salary_display']}\n'
      'salary_label=${job['salary_label']}\n'
      'min_salary=${job['min_salary']}\n'
      'max_salary=${job['max_salary']}\n'
      'salary=${job['salary']}\n'
      'parsed=${JobModel.extractSalaryFields(job)}',
      name: 'CreateJobSalaryDebug',
    );
  }

  static String _normalizeJobType(String? type) {
    if (type == null || type.trim().isEmpty) return 'full_time';
    final normalized =
        type.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (normalized.contains('part')) return 'part_time';
    if (normalized.contains('contract')) return 'contract';
    if (normalized.contains('full')) return 'full_time';
    return 'full_time';
  }

  void _applySalaryPrefill(int? min, int? max, String? range) {
    if (min != null || max != null) {
      salaryMinCtrl.text = min?.toString() ?? '';
      salaryMaxCtrl.text = max?.toString() ?? '';
      showSalaryFields.value = true;
      return;
    }
    final parsed = JobModel.parseSalaryRange(range);
    if (parsed.$1 != null || parsed.$2 != null) {
      salaryMinCtrl.text = parsed.$1?.toString() ?? '';
      salaryMaxCtrl.text = parsed.$2?.toString() ?? '';
      showSalaryFields.value = true;
    }
  }

  // ─── Parse dynamic value to int (handles both int and String IDs) ─────
  static int? _toInt(dynamic v) => JobModel.toInt(v);

  static String? _locationNameOf(dynamic value) => locationNameOf(value);

  static String? _stringField(dynamic value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static String? _formText(dynamic value) {
    if (value is num) return value.toString();
    if (value is List) {
      return _stringField(value.whereType<String>().join(', '));
    }
    return _stringField(value);
  }

  /// True when [candidate] is the same free-text as Job Location
  /// (e.g. both "vijay nagar" / "vijay nagar, Indore").
  static bool _isSameLocationText(String? candidate, String? jobLocation) {
    if (candidate == null || jobLocation == null) return false;
    final a = candidate.trim().toLowerCase();
    final b = jobLocation.trim().toLowerCase();
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    // "vijay nagar" vs "vijay nagar, indore"
    final aFirst = a.split(RegExp(r'[,|/]| - ')).first.trim();
    final bFirst = b.split(RegExp(r'[,|/]| - ')).first.trim();
    return aFirst.isNotEmpty && aFirst == bFirst;
  }

  /// From "Depalpur, Indore" / "Indore - Depalpur" pick the tehsil part.
  static String? _tehsilFromDisplay(String? display, {String? cityName}) {
    final raw = display?.trim();
    if (raw == null || raw.isEmpty) return null;
    final city = cityName?.trim().toLowerCase();
    final parts = raw
        .split(RegExp(r'[,|/]| - '))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;
    if (parts.length == 1) {
      // Single token: ignore if it equals city name.
      if (city != null && parts.first.toLowerCase() == city) return null;
      return parts.first;
    }
    for (final part in parts) {
      if (city != null && part.toLowerCase() == city) continue;
      return part;
    }
    return null;
  }

  // ─── Pre-fill from raw API Map (job detail screen / dashboard) ─────────

  void _prefillFromMap(Map<String, dynamic> job) {
    isEditMode = true;
    titleCtrl.text = _stringField(job['job_title']) ??
        _stringField(job['title']) ??
        titleCtrl.text;
    descriptionCtrl.text = _stringField(job['description']) ?? descriptionCtrl.text;
    qualificationCtrl.text = _formText(job['required_qualification']) ??
        _formText(job['required_qualifications']) ??
        _formText(job['qualification']) ??
        qualificationCtrl.text;
    skillsCtrl.text = _formText(job['required_skills_text']) ??
        _formText(job['required_skills']) ??
        skillsCtrl.text;
    experienceCtrl.text = _formText(job['experience_required']) ??
        _formText(job['experience_label']) ??
        _formText(job['experience']) ??
        experienceCtrl.text;
    locationCtrl.text = _stringField(job['job_location']) ??
        _stringField(job['address']) ??
        _stringField(job['location']) ??
        locationCtrl.text;
    openingsCtrl.text =
        (job['number_of_openings'] ?? job['total_openings'] ?? 1).toString();
    selectedJobType.value = _normalizeJobType(job['job_type'] as String?);

    final salary = JobModel.extractSalaryFields(job);
    _applySalaryPrefill(
      salary.min,
      salary.max,
      job['salary_range'] as String? ??
          job['salary_display'] as String? ??
          job['salary_label'] as String?,
    );

    final cityData = job['city'];
    final jobLocationText = _stringField(job['job_location']) ??
        (job['location'] is String ? (job['location'] as String).trim() : null);

    // Tehsil/village only — never treat free-text job_location / area as tehsil.
    final localityData = job['locality'] ??
        job['tehsil'] ??
        job['village'] ??
        job['taluka'] ??
        (job['location'] is Map
            ? (job['location']['locality'] ??
                job['location']['tehsil'] ??
                job['location']['village'])
            : null) ??
        (job['address'] is Map
            ? (job['address']['locality'] ??
                job['address']['tehsil'] ??
                job['address']['village'])
            : null);

    _editCityId = parseLocationId(job['city_id']) ??
        parseLocationId(cityData) ??
        (job['location'] is Map
            ? parseLocationId(job['location']['city_id']) ??
                parseLocationId(job['location']['city'])
            : null) ??
        (job['address'] is Map
            ? parseLocationId(job['address']['city_id']) ??
                parseLocationId(job['address']['city'])
            : null) ??
        _editCityId;

    _editCityName = _locationNameOf(cityData) ??
        _locationNameOf(job['city_name']) ??
        (job['location'] is Map
            ? _locationNameOf(job['location']['city'])
            : null) ??
        (job['address'] is Map
            ? _locationNameOf(job['address']['city'])
            : null);

    _editLocalityId = parseLocationId(job['locality_id']) ??
        parseLocationId(job['localityId']) ??
        parseLocationId(job['tehsil_id']) ??
        parseLocationId(job['village_id']) ??
        parseLocationId(job['taluka_id']) ??
        // `locality` may be an id (734), a map, or a name string.
        parseLocationId(localityData) ??
        (job['location'] is Map
            ? parseLocationId(job['location']['locality_id']) ??
                parseLocationId(job['location']['tehsil_id']) ??
                parseLocationId(job['location']['village_id']) ??
                parseLocationId(job['location']['locality'])
            : null) ??
        (job['address'] is Map
            ? parseLocationId(job['address']['locality_id']) ??
                parseLocationId(job['address']['tehsil_id']) ??
                parseLocationId(job['address']['locality'])
            : null) ??
        _editLocalityId;

    // Prefer explicit tehsil/locality names; drop values that are clearly the
    // free-text Job Location (e.g. both "vijay nagar").
    var resolvedName = _locationNameOf(localityData) ??
        _locationNameOf(job['locality_name']) ??
        _locationNameOf(job['localityName']) ??
        _locationNameOf(job['tehsil_name']) ??
        _locationNameOf(job['village_name']) ??
        _locationNameOf(job['taluka_name']);

    if (_isSameLocationText(resolvedName, jobLocationText)) {
      resolvedName = null;
    }

    // location_display can be "mhow, Indore" while job_location is "vijay nagar".
    if (resolvedName == null) {
      final locationDisplay = _stringField(job['location_display']);
      if (locationDisplay != null &&
          !_isSameLocationText(locationDisplay, jobLocationText)) {
        resolvedName = _tehsilFromDisplay(
          locationDisplay,
          cityName: _editCityName,
        );
        if (_isSameLocationText(resolvedName, jobLocationText)) {
          resolvedName = null;
        }
      }
    }

    _editLocalityName = resolvedName ?? _editLocalityName;
    _editLocalityType = _stringField(job['locality_type']) ??
        (localityData is Map ? _stringField(localityData['type']) : null) ??
        (job['village_id'] != null || job['village'] != null ? 'village' : null) ??
        _editLocalityType;

    developer.log(
      'EditJob location prefill: cityId=$_editCityId '
      'localityId=$_editLocalityId localityName=$_editLocalityName '
      'jobLocation=$jobLocationText '
      'keys=${job.keys.where((k) => k.toString().toLowerCase().contains('loc') || k.toString().toLowerCase().contains('teh') || k.toString().toLowerCase().contains('vill') || k.toString().toLowerCase().contains('city') || k.toString().toLowerCase().contains('address')).toList()} '
      'locality=${job['locality']} tehsil=${job['tehsil']} locality_id=${job['locality_id']} tehsil_id=${job['tehsil_id']}',
      name: 'CreateJobLocationDebug',
    );

    final deadline = job['application_deadline'] as String?;
    if (deadline != null && deadline.isNotEmpty) {
      selectedDate.value = DateTime.tryParse(deadline);
    }
    final deadlineTime = job['application_deadline_time'] as String?;
    if (deadlineTime != null && deadlineTime.isNotEmpty) {
      selectedTime.value = _parseTime(deadlineTime);
    }

    final category = job['job_category'] ?? job['category'];
    catId = _toInt(job['job_category_id']) ??
        _toInt(job['cat_id']) ??
        _toInt(job['category_id']) ??
        (category is Map ? _toInt(category['id']) : null) ??
        catId;
    subCatId = JobModel.subcategoryIdFrom(job) ?? subCatId;
    categoryLabel = _stringField(job['category_name_parent']) ??
        (category is Map ? _stringField(category['name']) : _stringField(category)) ??
        categoryLabel;
    selectedTargetUserType.value =
        JobModel.audienceFrom(job) ?? selectedTargetUserType.value;
    _prefillPostingStatus(
      JobModel.postingStatusFromMap(job),
      hasExplicitStatus: _stringField(job['status']) != null ||
          _stringField(job['job_state']) != null,
    );
  }

  void _prefillPostingStatus(String? status, {bool hasExplicitStatus = true}) {
    if (status == null) return;
    // Visibility-only data cannot replace a known draft lifecycle.
    if (!hasExplicitStatus && status != 'closed' &&
        selectedStatus.value == 'draft') {
      return;
    }
    _originalPostingStatus = status;
    selectedStatus.value = status;
  }

  // ─── Parse "06:00 PM" → TimeOfDay ──────────────────────────────────────

  TimeOfDay? _parseTime(String timeStr) {
    try {
      final parts = timeStr.trim().split(' ');
      if (parts.length != 2) return null;
      final timeParts = parts[0].split(':');
      if (timeParts.length != 2) return null;
      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final period = parts[1].toUpperCase();
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return null;
    }
  }

  @override
  void onClose() {
    titleFocus.dispose();
    descriptionFocus.dispose();
    skillsFocus.dispose();
    experienceFocus.dispose();
    salaryMinFocus.dispose();
    salaryMaxFocus.dispose();
    openingsFocus.dispose();
    locationFocus.dispose();
    // Defer TextEditingController disposal until AFTER the route exit
    // animation finishes (~300 ms). Disposing immediately causes
    // 'TextEditingController used after dispose' and Theme-ancestor
    // assertions because the route widget tree is still rendering
    // during the animation.
    final refs = [
      titleCtrl, descriptionCtrl, qualificationCtrl,
      skillsCtrl, experienceCtrl, locationCtrl,
      openingsCtrl, salaryMinCtrl, salaryMaxCtrl,
    ];
    Future.delayed(const Duration(milliseconds: 400), () {
      for (final c in refs) {
        c.dispose();
      }
    });
    super.onClose();
  }

  void setJobType(String type) => selectedJobType.value = type;

  void toggleSalaryFields() =>
      showSalaryFields.value = !showSalaryFields.value;

  Future<void> pickDate(BuildContext context) async {
    unfocusAllFields();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) selectedDate.value = picked;
  }

  Future<void> pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          selectedTime.value ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null) selectedTime.value = picked;
  }

  String get formattedDate {
    final d = selectedDate.value;
    if (d == null) return '';
    return '${d.day} ${_monthName(d.month)} ${d.year}';
  }

  String get formattedTime {
    final t = selectedTime.value;
    if (t == null) return '';
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  String _monthName(int m) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[m];
  }

  // ─── Submit (create or update) ──────────────────────────────────────────

  static Map<String, dynamic> _salaryPayload(int? min, int? max) {
    if (min == null && max == null) return const {};

    final fields = <String, dynamic>{};
    if (min != null) {
      fields['salary_min'] = min;
      fields['minimum_salary'] = min.toStringAsFixed(2);
    }
    if (max != null) {
      fields['salary_max'] = max;
      fields['maximum_salary'] = max.toStringAsFixed(2);
    }
    if (min != null && max != null) {
      fields['salary_type'] = 'monthly';
    }
    return fields;
  }

  Future<void> submit() async {
    if (isLoading || isPrefilling.value) return;
    if (isEditMode && editJobId.isEmpty) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    submitted.value = true;
    if (!FormFocusHelper.validateAndFocus(formKey, requestFocus: false)) return;

    // Category is required; subcategory is optional (admin may omit it).
    if (catId == null) {
      categoryError.value = TKeys.pleaseSelectCategory.tr;
      FormFocusHelper.scrollTo(categoryFieldKey.currentContext);
      showError(TKeys.pleaseSelectCategory.tr);
      return;
    }

    final cityId = locationPicker.cityId ?? _editCityId;
    final localityId = locationPicker.localityId ?? _editLocalityId;
    final localityType = localityId == _editLocalityId
        ? _editLocalityType ?? locationPicker.localityType
        : locationPicker.localityType;
    final hasCompleteLocality =
        localityId != null && localityType != null && localityType.isNotEmpty;

    // Build salary values
    final salaryMin = int.tryParse(salaryMinCtrl.text.trim());
    final salaryMax = int.tryParse(salaryMaxCtrl.text.trim());
    if (salaryMin != null &&
        salaryMax != null &&
        salaryMax <= salaryMin) {
      showError(TKeys.maxSalaryGreaterThanMin.tr);
      return;
    }

    // Format deadline
    String? deadline;
    if (selectedDate.value != null) {
      final d = selectedDate.value!;
      deadline =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    final status = selectedStatus.value;
    if (status == 'draft' && !canSaveAsDraft) {
      showError(TKeys.publishedJobCannotBeDraft.tr);
      return;
    }
    final sendStatus = !isEditMode ||
        (status == 'active' && originalPostingStatus != 'active');
    final payload = <String, dynamic>{
      'title': titleCtrl.text.trim(),
      if (descriptionCtrl.text.trim().isNotEmpty)
        'description': descriptionCtrl.text.trim(),
      if (qualificationCtrl.text.trim().isNotEmpty)
        'required_qualification': qualificationCtrl.text.trim(),
      if (skillsCtrl.text.trim().isNotEmpty)
        'required_skills': skillsCtrl.text.trim(),
      if (experienceCtrl.text.trim().isNotEmpty)
        'experience_required': experienceCtrl.text.trim(),
      ..._salaryPayload(salaryMin, salaryMax),
      if (locationCtrl.text.trim().isNotEmpty)
        'job_location': locationCtrl.text.trim(),
      if (cityId != null) 'city_id': cityId,
      if (hasCompleteLocality) 'locality_type': localityType,
      if (hasCompleteLocality) 'locality_id': localityId,
      'job_type': selectedJobType.value,
      if (selectedTargetUserType.value.isNotEmpty)
        'target_user_type': selectedTargetUserType.value,
      'number_of_openings': int.tryParse(openingsCtrl.text.trim()) ?? 1,
      if (deadline != null) 'application_deadline': deadline,
      if (selectedTime.value != null)
        'application_deadline_time': formattedTime,
      if (catId != null) 'job_category_id': catId,
      if (subCatId != null) 'subcategory_id': subCatId,
      if (sendStatus) 'status': status,
      if (sendStatus) 'is_active': status == 'active',
    };

    unfocusAllFields();
    setLoading();
    try {
      final result = isEditMode
          ? await _repo.updateJobById(editJobId, payload)
          : await _repo.createJob(payload);

      if (isClosed) return;
      setSuccess();
      if (result.success) {
        final actualStatus = result.data?.postingStatus;
        if (isEditMode && sendStatus && actualStatus != status) {
          showError(JobModel.postingStatusError(status, actualStatus));
          return;
        }
        final msg = result.message.isNotEmpty
            ? result.message
            : isEditMode
                ? TKeys.jobUpdatedSuccess.tr
                : TKeys.jobCreatedSuccess.tr;
        final savedJob = result.data;
        final main = MainController.to;
        final savedStatus = actualStatus ??
            (status.isEmpty ? main.selectedJobsStatus : status);
        Get.until(
          (route) => route.settings.name == AppRoutes.main || route.isFirst,
        );
        main.showSavedJob(
          status: savedStatus,
          createdJob: savedJob,
          savedJobId: isEditMode ? editJobId : null,
        );
        if (!isEditMode && status != actualStatus &&
            (status == 'draft' || actualStatus != null)) {
          main.showError(JobModel.postingStatusError(status, actualStatus));
        } else {
          main.showSuccess(msg);
        }
      } else {
        showError(result.message);
      }
    } catch (e) {
      if (isClosed) return;
      if (e is ApiException && e.statusCode == 422) {
        final errors = e.data?['errors'];
        if (errors is Map) {
          for (final value in errors.values) {
            final message = value is List && value.isNotEmpty ? value.first : value;
            if (message is String && message.trim().isNotEmpty) {
              setError(message);
              showError(message);
              return;
            }
          }
        }
      }
      handleException(e);
    }
  }
}
