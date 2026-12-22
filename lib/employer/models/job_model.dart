import 'package:get/get.dart';

import '../localization/translation_keys.dart';

class JobModel {
  final String id;
  final String companyId;
  final String? companyName;
  final String? companyLogo;
  final String title;
  final String? category;
  final String? categoryTag;
  final String? description;
  final List<String> skills;
  final String? requiredSkillsText;
  final String? qualification;
  final String? experience;
  final int? salaryMin;
  final int? salaryMax;
  final String? salaryRange;
  final String? location;
  final String? locationDisplay;
  final String? city;
  final String? state;
  final int? stateId;
  final int? cityId;
  final int? localityId;
  final String? localityName;
  final String? localityType;
  final List<String> jobLocations;
  final String jobType;
  final int openings;
  final String status; // active, paused, closed, draft, published
  final bool isActive;
  final String? statusLabel;
  /// API: active | inactive | closed
  final String? jobState;
  final String? jobStateLabel;
  /// API: manually_closed | vacancies_filled | null
  final String? inactiveReason;
  final bool isVacanciesFilled;
  final int hiredCount;
  final int remainingOpenings;
  final int applicationsCount;
  final int shortlistedCount;
  final String? applicantsLabel;
  final String? displayDate;
  final String? applicationDeadline;
  final String? applicationDeadlineTime;
  final int? catId;
  final int? subCatId;
  final String? targetUserType; // 'educated' | 'uneducated' | 'both'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const JobModel({
    required this.id,
    required this.companyId,
    this.companyName,
    this.companyLogo,
    required this.title,
    this.category,
    this.categoryTag,
    this.description,
    this.skills = const [],
    this.requiredSkillsText,
    this.qualification,
    this.experience,
    this.salaryMin,
    this.salaryMax,
    this.salaryRange,
    this.location,
    this.locationDisplay,
    this.city,
    this.state,
    this.stateId,
    this.cityId,
    this.localityId,
    this.localityName,
    this.localityType,
    this.jobLocations = const [],
    this.jobType = 'Full-time',
    this.openings = 1,
    this.status = 'active',
    this.isActive = true,
    this.statusLabel,
    this.jobState,
    this.jobStateLabel,
    this.inactiveReason,
    this.isVacanciesFilled = false,
    this.hiredCount = 0,
    this.remainingOpenings = 0,
    this.applicationsCount = 0,
    this.shortlistedCount = 0,
    this.applicantsLabel,
    this.displayDate,
    this.applicationDeadline,
    this.applicationDeadlineTime,
    this.catId,
    this.subCatId,
    this.targetUserType,
    this.createdAt,
    this.updatedAt,
  });

  static int? subcategoryIdFrom(Map<String, dynamic> json) {
    for (final key in const [
      'subcategory_id', 'sub_category_id', 'sub_cat_id', 'job_subcategory_id',
      'job_sub_category_id', 'subcategory', 'sub_category', 'job_subcategory',
      'job_sub_category', 'subCategory',
    ]) {
      final raw = json[key];
      final id = _toInt(raw is Map ? raw['id'] : raw);
      if (id != null && id > 0) return id;
    }
    return null;
  }

  static String? audienceFrom(Map<String, dynamic> json) {
    for (final key in const ['target_user_type', 'target_audience', 'targetUserType']) {
      final raw = json[key];
      final value = raw is Map ? raw['value'] ?? raw['name'] : raw;
      switch (value?.toString().trim().toLowerCase().replaceAll(RegExp(r'[ _-]'), '')) {
        case 'uneducated':
        case 'general':
        case 'nonprofessional':
          return 'uneducated';
        case 'educated':
        case 'professional':
          return 'educated';
        case 'both':
          return 'both';
      }
    }
    return null;
  }

  factory JobModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = _statusCode(json['status']);
    final jobState = _statusCode(json['job_state']);
    final inactiveReason = (json['inactive_reason'] as String?)?.trim();
    final openingsCount = openingsFromMap(json);
    final hiredCountVal = hiredCountFromMap(json);
    final remainingVal = remainingOpeningsFromMap(json);
    final isVacanciesFilled = isVacanciesFilledFromMap(json);
    final isActive = !isDraftFromMap(json) &&
        (_activeFlagFromMap(json) ?? true);

    // state/city can be a string or a Map from different API endpoints
    final stateRaw = json['state'];
    final cityRaw = json['city'];
    final stateName = stateRaw is Map
        ? stateRaw['name'] as String?
        : stateRaw as String?;
    final cityName = cityRaw is Map
        ? cityRaw['name'] as String?
        : cityRaw as String?;
    final stateId = _toInt(json['state_id']) ??
        (stateRaw is Map ? _toInt(stateRaw['id']) : null);
    final cityId = _toInt(json['city_id']) ??
        (cityRaw is Map ? _toInt(cityRaw['id']) : null);

    final localityRaw =
        json['locality'] ?? json['tehsil'] ?? json['village'];
    final localityId = _toInt(json['locality_id']) ??
        _toInt(json['localityId']) ??
        _toInt(json['tehsil_id']) ??
        _toInt(json['village_id']) ??
        (localityRaw is Map
            ? _toInt(localityRaw['id'])
            : _toInt(localityRaw));
    final jobLocationText = json['job_location'] as String? ??
        (json['location'] is String ? json['location'] as String : null);
    String? localityName = localityRaw is Map
        ? (localityRaw['name'] as String? ??
            localityRaw['label'] as String? ??
            localityRaw['title'] as String?)
        : (localityRaw is String && int.tryParse(localityRaw.trim()) == null
            ? localityRaw.trim()
            : null) ??
            json['locality_name'] as String? ??
            json['localityName'] as String? ??
            json['tehsil_name'] as String? ??
            json['village_name'] as String?;
    // Backend sometimes echoes free-text job_location into locality — ignore it.
    if (localityName != null &&
        jobLocationText != null &&
        _isFreeTextLocationEcho(localityName, jobLocationText)) {
      localityName = null;
    }
    final localityType = json['locality_type'] as String? ??
        (localityRaw is Map ? localityRaw['type'] as String? : null);

    final rawSkills = json['required_skills'] ?? json['skills'];
    final skills = switch (rawSkills) {
      List values => values.map((value) => value.toString()).toList(),
      String value => value
          .split(',')
          .map((skill) => skill.trim())
          .where((skill) => skill.isNotEmpty)
          .toList(),
      _ => const <String>[],
    };
    final salaryFields = extractSalaryFields(json);

    return JobModel(
      id: (json['id'] as Object?)?.toString() ?? '',
      companyId: (json['company_id'] as Object?)?.toString() ?? '',
      companyName: json['company_name'] as String?,
      companyLogo: json['company_logo'] as String?,
      title: json['job_title'] as String? ?? json['title'] as String? ?? '',
      category: json['category_name_parent'] as String? ??
          (json['category'] is Map
              ? json['category']['name']?.toString()
              : json['category']?.toString()),
      categoryTag: json['category_tag'] as String?,
      description: json['description'] as String?,
      skills: skills,
      requiredSkillsText: json['required_skills_text'] as String? ??
          (rawSkills is String ? rawSkills : null),
      qualification: json['required_qualification'] as String? ??
          json['qualification'] as String?,
      experience: json['experience_required'] as String? ??
          json['experience'] as String?,
      salaryMin: salaryFields.min,
      salaryMax: salaryFields.max,
      salaryRange: json['salary_range'] as String? ??
          json['salary_display'] as String? ??
          json['salary_label'] as String?,
      location: json['job_location'] as String? ?? json['location'] as String?,
      locationDisplay: json['location_display'] as String?,
      city: cityName,
      state: stateName,
      stateId: stateId,
      cityId: cityId,
      localityId: localityId,
      localityName: localityName,
      localityType: localityType,
      jobLocations: (json['job_locations'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      jobType: json['job_type'] as String? ?? 'Full-time',
      openings: openingsCount > 0 ? openingsCount : 1,
      status: rawStatus ?? jobState ?? (isActive ? 'active' : 'inactive'),
      isActive: isActive && !isVacanciesFilled,
      statusLabel: json['status_label'] as String?,
      jobState: isVacanciesFilled ? 'closed' : jobState,
      jobStateLabel: json['job_state_label'] as String?,
      inactiveReason: isVacanciesFilled && inactiveReason == null
          ? 'vacancies_filled'
          : inactiveReason,
      isVacanciesFilled: isVacanciesFilled,
      hiredCount: hiredCountVal,
      remainingOpenings: remainingVal ??
          (openingsCount > 0
              ? (openingsCount - hiredCountVal).clamp(0, openingsCount)
              : 0),
      applicationsCount: applicationsCountFromMap(json),
      shortlistedCount: shortlistedCountFromMap(json),
      applicantsLabel: json['applicants_label'] as String?,
      displayDate: json['display_date'] as String?,
      applicationDeadline: json['application_deadline'] as String?,
      applicationDeadlineTime: json['application_deadline_time'] as String?,
      catId: _toInt(json['job_category_id']) ??
          _toInt(json['cat_id']) ??
          _toInt(json['category_id']) ??
          (json['job_category'] is Map ? _toInt(json['job_category']['id']) : null) ??
          (json['category'] is Map ? _toInt(json['category']['id']) : null),
      subCatId: subcategoryIdFrom(json),
      targetUserType: audienceFrom(json),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  /// Permanently closed after all vacancies hired — no activate/deactivate.
  bool get isPermanentlyClosed => isVacanciesFilled;

  bool get isDraft =>
      _statusCode(status) == 'draft' || _statusCode(jobState) == 'draft';

  String get postingStatus {
    if (isPermanentlyClosed) return 'closed';
    if (isDraft) return 'draft';
    return isActive ? 'active' : 'inactive';
  }

  static String postingStatusLabel(String? status) => switch (status) {
    'active' => TKeys.jobActive.tr,
    'draft' => TKeys.statusDraft.tr,
    'closed' => TKeys.jobClosed.tr,
    'inactive' => TKeys.jobInactive.tr,
    _ => '',
  };

  static String postingStatusError(String requested, String? actual) {
    final requestedLabel = postingStatusLabel(requested);
    return actual == null
        ? TKeys.jobStatusUnconfirmed.trParams({'requested': requestedLabel})
        : TKeys.jobStatusMismatch.trParams({
            'requested': requestedLabel,
            'actual': postingStatusLabel(actual),
          });
  }

  /// Employer may toggle Active ↔ Inactive (incl. manually_closed).
  bool get canToggleActiveStatus => !isPermanentlyClosed;

  /// Employer manually paused/closed — can reactivate.
  bool get isManuallyClosed =>
      inactiveReason?.toLowerCase() == 'manually_closed';

  /// Shortlist chip text from API count (localized).
  String get shortlistedDisplay =>
      TKeys.shortlistedCount.trParams({'count': '$shortlistedCount'});

  String get hiredDisplay =>
      TKeys.hiredCount.trParams({'count': '$hiredCount'});

  /// Applied badge — keep API label when present.
  String get appliedDisplay {
    final label = applicantsLabel?.trim() ?? '';
    if (label.isNotEmpty) return label;
    return TKeys.appliedCount.trParams({'count': '$applicationsCount'});
  }

  static int openingsFromMap(Map<String, dynamic> json) {
    return _toInt(json['number_of_openings']) ??
        _toInt(json['total_openings']) ??
        _toInt(json['openings']) ??
        0;
  }

  static int hiredCountFromMap(Map<String, dynamic> json) {
    final direct = _toInt(json['hired_count']) ?? 0;
    final counts = json['candidate_counts'];
    if (counts is Map) {
      final fromCounts = _toInt(counts['hired']) ?? 0;
      return fromCounts > direct ? fromCounts : direct;
    }
    return direct;
  }

  static int hiredCountFromDetail(Map<String, dynamic> detail) {
    final job = detail['job'];
    var count = hiredCountFromMap({
      if (job is Map) ...Map<String, dynamic>.from(job),
    });
    final candidateCounts = detail['candidate_counts'];
    final totalsCount = candidateCounts is Map ? _toInt(candidateCounts['hired']) : null;
    if (totalsCount != null && totalsCount > count) count = totalsCount;
    final tabs = detail['candidate_tabs'];
    if (tabs is List) {
      for (final tab in tabs.whereType<Map>()) {
        if (tab['key'] != 'hired') continue;
        final tabCount = _toInt(tab['count']);
        if (tabCount != null && tabCount > count) count = tabCount;
      }
    }
    return count;
  }

  static int? remainingOpeningsFromMap(Map<String, dynamic> json) {
    return _toInt(json['remaining_openings']);
  }

  /// True when every opening is filled, using API flags or hire counters.
  static bool isVacanciesFilledFromMap(Map<String, dynamic> json) {
    final reason = (json['inactive_reason'] as String?)?.toLowerCase();
    final state = (json['job_state'] as String?)?.toLowerCase();
    if (json['is_vacancies_filled'] == true) return true;
    if (reason == 'vacancies_filled') return true;
    if (state == 'closed' && reason != 'manually_closed') return true;

    final openings = openingsFromMap(json);
    if (openings <= 0) return false;

    final remaining = remainingOpeningsFromMap(json);
    if (remaining != null && remaining <= 0 && !isDraftFromMap(json)) {
      return true;
    }

    return hiredCountFromMap(json) >= openings;
  }

  static String? _statusCode(Object? value) {
    if (value is! String) return null;
    final code = value.trim().toLowerCase();
    return code.isEmpty ? null : code;
  }

  static bool isDraftFromMap(Map<String, dynamic> json) =>
      _statusCode(json['status']) == 'draft' ||
      _statusCode(json['job_state']) == 'draft';

  static bool hasActiveDraftConflict(Map<String, dynamic> json) =>
      isDraftFromMap(json) && _activeFlagFromMap(json) == true;

  static bool? _activeFlagFromMap(Map<String, dynamic> json) {
    final active = json['is_active'];
    if (active is bool) return active;
    if (active == 0 || active == '0' || active == 'false') return false;
    if (active == 1 || active == '1' || active == 'true') return true;
    final status = _statusCode(json['job_state']) ?? _statusCode(json['status']);
    return status == null ? null : status == 'active' || status == 'published';
  }

  static String? postingStatusFromMap(Map<String, dynamic> json) {
    if (isVacanciesFilledFromMap(json)) return 'closed';
    if (isDraftFromMap(json)) return 'draft';
    return switch (_activeFlagFromMap(json)) {
      true => 'active',
      false => 'inactive',
      null => null,
    };
  }

  static bool isActiveFromMap(Map<String, dynamic> json) =>
      postingStatusFromMap(json) == 'active';

  /// Normalises raw API maps so filled vacancies never stay active in UI.
  /// Also stamps shortlist/hire counts from alternate API keys for all job cards.
  static Map<String, dynamic> normalizeJobMap(Map<String, dynamic> json) {
    final map = Map<String, dynamic>.from(json);
    map['shortlisted_count'] = shortlistedCountFromMap(map);
    map['hired_count'] = hiredCountFromMap(map);
    map['applicants_count'] = applicationsCountFromMap(map);

    if (!isVacanciesFilledFromMap(map)) return map;

    final openings = openingsFromMap(map);
    map['is_vacancies_filled'] = true;
    map['is_active'] = false;
    map['job_state'] = 'closed';
    map['inactive_reason'] = 'vacancies_filled';
    map['remaining_openings'] = remainingOpeningsFromMap(map) ?? 0;
    if (openings > 0) {
      map['hired_count'] ??= openings;
    }
    return map;
  }

  /// Whether Active/Inactive toggle should be shown for a raw API job map.
  static bool canToggleActiveStatusFromMap(Map<String, dynamic> json) {
    return !isVacanciesFilledFromMap(json);
  }

  static bool isPermanentlyClosedFromMap(Map<String, dynamic> json) {
    return isVacanciesFilledFromMap(json);
  }

  /// Reads shortlisted count from every known job API field shape.
  static int shortlistedCountFromMap(Map<String, dynamic> json) {
    final direct = _toInt(json['shortlisted_count']) ??
        _toInt(json['shortlist_count']) ??
        _toInt(json['total_shortlisted']) ??
        _toInt(json['shortlisted']) ??
        0;
    final counts = json['candidate_counts'];
    if (counts is! Map) return direct;

    final shortlisted =
        _toInt(counts['shortlisted']) ?? _toInt(counts['shortlist']) ?? 0;
    final underReview =
        _toInt(counts['under_review']) ?? _toInt(counts['review']) ?? 0;
    final fromCounts = shortlisted + underReview;
    return direct > fromCounts ? direct : fromCounts;
  }

  static int shortlistedCountFromDetail(Map<String, dynamic> detail) {
    final job = detail['job'];
    final fromJob = job is Map
        ? shortlistedCountFromMap(Map<String, dynamic>.from(job))
        : 0;
    final fromCounts = shortlistedCountFromMap({
      'candidate_counts': detail['candidate_counts'],
    });
    final tabs = <String, int>{};
    final rawTabs = detail['candidate_tabs'];
    if (rawTabs is List) {
      for (final tab in rawTabs.whereType<Map>()) {
        tabs[tab['key'].toString()] = _toInt(tab['count']) ?? 0;
      }
    }
    final fromTabs = shortlistedCountFromMap({'candidate_counts': tabs});
    return [fromJob, fromCounts, fromTabs].reduce((a, b) => a > b ? a : b);
  }

  static int applicationsCountFromMap(Map<String, dynamic> json) {
    final direct = _toInt(json['applicants_count']) ??
        _toInt(json['applications_count']) ??
        _toInt(json['applied_count']) ??
        _toInt(json['total_candidates']);
    if (direct != null) return direct;

    final counts = json['candidate_counts'];
    final applied = counts is Map ? _toInt(counts['applied']) : null;
    if (applied != null) return applied;

    final label = json['applicants_label']?.toString().trim() ?? '';
    return int.tryParse(RegExp(r'^\d+').stringMatch(label) ?? '') ?? 0;
  }

  /// Prefer API-provided shortlist label; else localized "@count Shortlisted".
  static String shortlistedDisplayFromMap(Map<String, dynamic> json) {
    for (final key in [
      'shortlisted_label',
      'shortlisted_count_label',
      'shortlist_label',
    ]) {
      final label = json[key]?.toString().trim() ?? '';
      if (label.isNotEmpty) return label;
    }
    final count = shortlistedCountFromMap(json);
    return TKeys.shortlistedCount.trParams({'count': '$count'});
  }

  static String hiredDisplayFromMap(Map<String, dynamic> json) {
    for (final key in ['hired_label', 'hired_count_label']) {
      final label = json[key]?.toString().trim() ?? '';
      if (label.isNotEmpty) return label;
    }
    final count = hiredCountFromMap(json);
    return TKeys.hiredCount.trParams({'count': '$count'});
  }

  /// Applied badge text — keep original API applicants_label when present.
  static String appliedDisplayFromMap(Map<String, dynamic> json) {
    final label = (json['applicants_label']?.toString() ?? '').trim();
    if (label.isNotEmpty) return label;
    final count = applicationsCountFromMap(json);
    return TKeys.appliedCount.trParams({'count': '$count'});
  }

  /// Public helper for parsing numeric API values.
  static int? toInt(dynamic v) => _toInt(v);

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) {
      final trimmed = v.trim();
      if (trimmed.isEmpty) return null;
      final asInt = int.tryParse(trimmed);
      if (asInt != null) return asInt;
      final asDouble = double.tryParse(trimmed);
      if (asDouble != null) return asDouble.toInt();
    }
    return null;
  }

  /// Detects when API copies free-text job_location into locality fields.
  static bool _isFreeTextLocationEcho(String localityName, String jobLocation) {
    final a = localityName.trim().toLowerCase();
    final b = jobLocation.trim().toLowerCase();
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    final aFirst = a.split(RegExp(r'[,|/]| - ')).first.trim();
    final bFirst = b.split(RegExp(r'[,|/]| - ')).first.trim();
    return aFirst.isNotEmpty && aFirst == bFirst;
  }

  /// Reads salary min/max from every known API field shape.
  static ({int? min, int? max}) extractSalaryFields(Map<String, dynamic> json) {
    int? min = _toInt(json['salary_min']) ??
        _toInt(json['min_salary']) ??
        _toInt(json['minimum_salary']);
    int? max = _toInt(json['salary_max']) ??
        _toInt(json['max_salary']) ??
        _toInt(json['maximum_salary']);

    final salaryObj = json['salary'];
    if (salaryObj is Map) {
      min ??= _toInt(salaryObj['min']) ??
          _toInt(salaryObj['salary_min']) ??
          _toInt(salaryObj['min_salary']) ??
          _toInt(salaryObj['minimum_salary']);
      max ??= _toInt(salaryObj['max']) ??
          _toInt(salaryObj['salary_max']) ??
          _toInt(salaryObj['max_salary']) ??
          _toInt(salaryObj['maximum_salary']);
    }

    if (min != null || max != null) {
      return (min: min, max: max);
    }

    final rangeText = json['salary_range'] as String? ??
        json['salary_display'] as String? ??
        json['salary_label'] as String? ??
        json['formatted_salary'] as String?;

    if (rangeText != null && rangeText.trim().isNotEmpty) {
      final normalized = rangeText.trim().toLowerCase();
      if (normalized != 'negotiable' && normalized != 'not disclosed') {
        final parsed = parseSalaryRange(rangeText);
        return (min: parsed.$1, max: parsed.$2);
      }
    }

    return (min: null, max: null);
  }

  static (int?, int?) parseSalaryRange(String? range) {
    if (range == null || range.trim().isEmpty) return (null, null);

    var text = range
        .replaceAll(RegExp(r'/month|/year|per month', caseSensitive: false), '')
        .trim();

    final parts = text.split(RegExp(r'\s*(?:[-–—]|to)\s*', caseSensitive: false));
    if (parts.length >= 2) {
      final min = _parseSalaryAmount(parts[0]);
      final max = _parseSalaryAmount(parts[1]);
      if (min != null || max != null) return (min, max);
    }

    return (null, null);
  }

  static int? _parseSalaryAmount(String raw) {
    var s = raw.replaceAll(RegExp(r'[₹,\s]'), '').trim().toUpperCase();
    if (s.isEmpty) return null;

    if (s.endsWith('K')) {
      final n = double.tryParse(s.substring(0, s.length - 1));
      return n != null ? (n * 1000).round() : null;
    }
    if (s.endsWith('L')) {
      final n = double.tryParse(s.substring(0, s.length - 1));
      return n != null ? (n * 100000).round() : null;
    }

    final asInt = int.tryParse(s);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(s);
    return asDouble?.round();
  }

  static int? _parseSalaryMin(String? range) => parseSalaryRange(range).$1;

  static int? _parseSalaryMax(String? range) => parseSalaryRange(range).$2;

  /// Fields the job-detail screen can paint before the full API response.
  Map<String, dynamic> toDetailPreview() => {
        ...toJson(),
        'id': id,
        'is_active': isActive,
        'job_state': jobState,
        'job_state_label': jobStateLabel,
        'status_label': statusLabel,
        'status_dot_label': statusLabel,
        'salary_range': salaryRange,
        'location_display': locationDisplay,
        'locality_name': localityName,
        'applicants_count': applicationsCount,
        'hired_count': hiredCount,
        'shortlisted_count': shortlistedCount,
        'inactive_reason': inactiveReason,
        'is_vacancies_filled': isVacanciesFilled,
        'company_name': companyName,
        'company_logo': companyLogo,
        'category_tag': categoryTag,
        'required_skills_text': requiredSkillsText,
        'display_date': displayDate,
      };

  Map<String, dynamic> toJson() => {
        'company_id': companyId,
        'title': title,
        'category': category,
        'description': description,
        'skills': skills,
        'qualification': qualification,
        'experience': experience,
        'salary_min': salaryMin,
        'salary_max': salaryMax,
        'location': location,
        'city': city,
        'state': state,
        'job_locations': jobLocations,
        'job_type': jobType,
        'openings': openings,
        'status': status,
      };

  String get jobTypeLabel {
    switch (jobType.toLowerCase()) {
      case 'full_time':
      case 'full-time':
        return 'Full Time';
      case 'part_time':
      case 'part-time':
        return 'Part Time';
      case 'contract':
        return 'Contract';
      case 'internship':
        return 'Internship';
      case 'freelance':
        return 'Freelance';
      default:
        return jobType
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .split(' ')
            .map((w) => w.isNotEmpty
                ? '${w[0].toUpperCase()}${w.substring(1)}'
                : w)
            .join(' ');
    }
  }

  String get salaryDisplay {
    if (salaryMin == null && salaryMax == null) {
      return TKeys.notSpecified.tr;
    }
    if (salaryMin != null && salaryMax != null) {
      return '₹${_formatSalary(salaryMin!)} - ₹${_formatSalary(salaryMax!)}';
    }
    if (salaryMin != null) return '₹${_formatSalary(salaryMin!)}+';
    return TKeys.upToAmount.trParams({
      'amount': '₹${_formatSalary(salaryMax!)}',
    });
  }

  static String _formatSalary(int amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K';
    }
    return amount.toString();
  }
}
