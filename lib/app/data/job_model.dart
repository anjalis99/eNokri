import '../services/unseen_jobs_store.dart';
import '../../shared/rejection_reason.dart';
import '../utils/application_status_utils.dart';
import 'job_recommendation.dart';

typedef JobApplicationCapacity = ({int? openings, int? hired});

enum JobApplicationAvailability {
  open,
  closed,
  filled,
  limitReached;

  static JobApplicationCapacity capacityFromJobJson(Map<String, dynamic> json) {
    int? countFrom(Map fields, List<String> keys) {
      for (final key in keys) {
        final count = int.tryParse(fields[key]?.toString().trim() ?? '');
        if (count != null && count >= 0) return count;
      }
      return null;
    }

    final counts = json['candidate_counts'];
    return (
      openings: countFrom(json, ['number_of_openings', 'total_openings', 'openings']),
      hired: (counts is Map ? countFrom(counts, ['hired']) : null) ??
          countFrom(json, ['hired_count']),
    );
  }

  static JobApplicationAvailability? fromJobJson(
    Map<String, dynamic> json, {
    JobApplicationCapacity? fallbackCapacity,
  }) {
    bool? flag(String key) {
      return switch (json[key]?.toString().trim().toLowerCase()) {
        'true' || '1' => true,
        'false' || '0' => false,
        _ => null,
      };
    }

    final state = json['job_state']?.toString().trim().toLowerCase();
    final status = json['status']?.toString().trim().toLowerCase();
    final remaining = num.tryParse(json['remaining_openings']?.toString() ?? '');
    final capacity = capacityFromJobJson(json);
    final openings = capacity.openings ?? fallbackCapacity?.openings;
    final hired = capacity.hired ?? fallbackCapacity?.hired;
    if (flag('is_vacancies_filled') == true ||
        json['inactive_reason'] == 'vacancies_filled' ||
        (remaining != null && remaining <= 0) ||
        (openings != null && openings > 0 && hired != null && hired >= openings)) {
      return filled;
    }

    const closedStatuses = {'draft', 'inactive', 'paused', 'closed', 'expired'};
    final accepting = flag('accepting_applications') ??
        flag('is_open_for_applications');
    if (flag('application_limit_reached') == true) {
      return limitReached;
    }
    final active = flag('is_active');
    if (accepting == false ||
        active == false ||
        closedStatuses.contains(state) ||
        closedStatuses.contains(status)) {
      return closed;
    }
    if (accepting == true ||
        active == true ||
        state == 'active' ||
        status == 'active' ||
        state == 'published' ||
        status == 'published') {
      return open;
    }
    return null;
  }

  static JobApplicationAvailability? fromApplyError(String message) {
    final text = message.toLowerCase().replaceAll('_', ' ');
    if (text.contains('application limit reached') ||
        text.contains('maximum number of applications') ||
        text.contains('application quota reached')) {
      return limitReached;
    }
    if (text.contains('vacancies') &&
        (text.contains('filled') || text.contains('not accepted'))) {
      return filled;
    }
    if (text.contains('not open for applications') ||
        text.contains('no longer accepting') ||
        text.contains('applications are closed') ||
        text.contains('application closed') ||
        text.contains('job is closed') ||
        text.contains('not accepting applications')) {
      return closed;
    }
    return null;
  }
}

class JobModel {
  final int id;
  final String title;
  final String employer;
  final String? companyLogo;
  final String location;
  final String jobType;
  final String workplaceType;
  final String experience;
  final String salaryDisplay;
  final int totalOpenings;
  final String openingsLabel;
  final String date;
  final String timePosted;
  final String categoryTag;
  /// Parent category id (`cat_id`) for home badge mapping.
  final int categoryId;
  final String description;
  final List<String> qualifications;
  final List<String> skills;
  final bool featured;
  final bool urgent;
  /// Parsed create/post time for "NEW" badge (optional).
  final DateTime? postedAt;
  /// Current user's application status when this job is already applied.
  final String applicationStatus;
  final String applicationStatusLabel;
  final String? applicationRejectionReason;
  final JobApplicationAvailability? applicationAvailability;
  final JobApplicationCapacity? applicationCapacity;
  final bool hasApplied;
  /// Parent category / subcategory display names (e.g. "मजदूरी", "हेल्पर").
  final String categoryName;
  final String subcategoryName;
  /// Set only on items from `recommended_jobs` / /recommended-jobs.
  final JobRecommendation? recommendation;

  const JobModel({
    required this.id,
    required this.title,
    required this.employer,
    this.companyLogo,
    required this.location,
    required this.jobType,
    this.workplaceType = '',
    required this.experience,
    required this.salaryDisplay,
    this.totalOpenings = 1,
    this.openingsLabel = '',
    required this.date,
    this.timePosted = '',
    this.categoryTag = '',
    this.categoryId = 0,
    this.description = '',
    this.qualifications = const [],
    this.skills = const [],
    this.featured = false,
    this.urgent = false,
    this.postedAt,
    this.applicationStatus = '',
    this.applicationStatusLabel = '',
    this.applicationRejectionReason,
    this.applicationAvailability,
    this.applicationCapacity,
    this.hasApplied = false,
    this.categoryName = '',
    this.subcategoryName = '',
    this.recommendation,
  });

  /// "Category > Subcategory", skipping empty parts.
  String get categoryPath => [categoryName, subcategoryName]
      .where((s) => s.trim().isNotEmpty)
      .join(' > ');

  String get categoryLabel => _firstLabel([subcategoryName, categoryTag, categoryName]);

  // Backward-compat getters used across views
  String get status => categoryTag;
  String get salaryRange => salaryDisplay;
  int get positions => totalOpenings;
  String get employerMessage => '';

  static String locationFromJson(Map json) {
    String label(Object? value) {
      if (value is Map) value = value['name'] ?? value['label'];
      if (value is! String || value.trim().toLowerCase() == 'null') return '';
      return value.trim();
    }

    for (final key in ['location_display', 'job_location', 'location']) {
      final value = label(json[key]);
      if (value.isNotEmpty) return value;
    }

    return {
      label(json['locality_name'] ?? json['locality'] ?? json['tehsil']),
      label(json['city_name'] ?? json['city']),
      label(json['state_name'] ?? json['state']),
    }.where((value) => value.isNotEmpty).join(', ');
  }

  static String employerNameFromJson(Map json) {
    final employer = json['employer'];
    final details = employer is Map ? employer : const {};
    final company = json['company'] ?? details['company'];
    return _firstLabel([
      details['name'],
      details['full_name'],
      json['employer_name'],
      details['display_name'],
      if (employer is String) employer,
      if (company is Map) company['name'],
      details['company_name'],
      json['company_name'],
    ]);
  }

  static ({String category, String subcategory}) categoryNamesFromJson(Map json) {
    final category = json['category'] ?? json['job_category'];
    final subcategory = json['subcategory'] ?? json['sub_category'];
    return (
      category: _firstLabel([
        json['category_name_parent'],
        if (category is Map) category['name'] else category,
        json['category_name'],
      ]),
      subcategory: _firstLabel([
        if (subcategory is Map) subcategory['name'] else subcategory,
        json['subcategory_name'],
      ]),
    );
  }

  static String categoryLabelFromJson(Map json) {
    final names = categoryNamesFromJson(json);
    return _firstLabel([names.subcategory, json['category_tag'], names.category]);
  }

  static String _firstLabel(List<Object?> values) {
    for (final value in values.whereType<String>()) {
      final label = value.trim();
      if (label.isNotEmpty && label.toLowerCase() != 'null') return label;
    }
    return '';
  }

  factory JobModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic value) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return null;
    }

    int asInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    final postedAtMap = asMap(json['posted_at']);
    final employerMap = asMap(json['employer']);
    final categoryMap = asMap(json['category']);
    final subcategoryMap = asMap(json['subcategory']);
    final categoryNames = categoryNamesFromJson(json);
    final appStatus = _applicationStatus(json);
    final capacity = JobApplicationAvailability.capacityFromJobJson(json);
    final categoryId = asInt(json['cat_id']) > 0
        ? asInt(json['cat_id'])
        : asInt(json['job_category_id']) > 0
            ? asInt(json['job_category_id'])
            : asInt(json['parent_category_id']) > 0
                ? asInt(json['parent_category_id'])
                : asInt(categoryMap?['id']) > 0
                    ? asInt(categoryMap?['id'])
                    : asInt(subcategoryMap?['job_category_id']);
    return JobModel(
      id: asInt(json['id']),
      title: json['title']?.toString() ?? '',
      employer: employerNameFromJson(json),
      companyLogo: employerMap?['company_logo']?.toString(),
      location: locationFromJson(json),
      jobType: json['job_type_label']?.toString() ?? '',
      workplaceType: json['workplace_type_label']?.toString() ?? '',
      experience: json['experience_required']?.toString() ?? '',
      salaryDisplay: json['salary_display']?.toString() ?? '',
      totalOpenings: capacity.openings ?? 1,
      openingsLabel: json['openings_label']?.toString() ?? '',
      date: postedAtMap?['date']?.toString() ?? '',
      timePosted: postedAtMap?['time']?.toString() ?? '',
      categoryTag: json['category_tag']?.toString() ?? '',
      categoryId: categoryId,
      description: json['description']?.toString() ?? '',
      qualifications: (json['required_qualifications'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      skills: (json['skills'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      featured: json['featured'] == true,
      urgent: json['urgent'] == true,
      postedAt: UnseenJobsStore.postedAtFromMap(json),
      applicationStatus: appStatus.status,
      applicationStatusLabel: appStatus.label,
      applicationRejectionReason: appStatus.status == 'rejected'
          ? rejectionReasonFromJson(json, allowGenericReason: true)
          : null,
      applicationAvailability: JobApplicationAvailability.fromJobJson(json),
      applicationCapacity: capacity,
      hasApplied: appStatus.status.isNotEmpty || hasAppliedFlag(json),
      categoryName: categoryNames.category,
      subcategoryName: categoryNames.subcategory,
      recommendation: JobRecommendation.fromJson(json['recommendation']),
    );
  }

  static bool hasAppliedFlag(Map<dynamic, dynamic> json) {
    return ['has_applied', 'is_applied', 'already_applied'].any(
      (key) => const {'true', '1'}.contains(
        json[key]?.toString().trim().toLowerCase(),
      ),
    );
  }

  static ({String status, String label}) _applicationStatus(
    Map<String, dynamic> json,
  ) {
    final nested = json['application'];
    final source = nested is Map
        ? {...json, ...Map<String, dynamic>.from(nested)}
        : json;
    final parsed = ApplicationStatusUtils.fromJson(source);
    if (!ApplicationStatusUtils.isUserApplicationStatus(parsed.status)) {
      return (status: '', label: '');
    }
    return parsed;
  }
}
