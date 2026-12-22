import 'api_config.dart';

/// Query parameters for job list APIs.
class JobsQueryParams {
  /// Server rejects /recommended-jobs `limit` above this with 422.
  static const int maxRecommendedLimit = 30;

  final int? categoryId;
  final int? subcategoryId;
  final int? cityId;
  final int? localityId;
  final String? localityType;
  final int? stateId;
  final String? cityName;
  final String? search;
  final int? minSalary;
  final int? maxSalary;
  final String? jobType;
  final int page;
  final int perPage;

  const JobsQueryParams({
    this.categoryId,
    this.subcategoryId,
    this.cityId,
    this.localityId,
    this.localityType,
    this.stateId,
    this.cityName,
    this.search,
    this.minSalary,
    this.maxSalary,
    this.jobType,
    this.page = 1,
    this.perPage = 20,
  });

  bool get hasFilters =>
      cityId != null ||
      localityId != null ||
      stateId != null ||
      (cityName != null && cityName!.trim().isNotEmpty) ||
      categoryId != null ||
      subcategoryId != null ||
      (search != null && search!.trim().isNotEmpty) ||
      minSalary != null ||
      maxSalary != null ||
      jobType != null;

  JobsQueryParams copyWith({
    int? categoryId,
    int? subcategoryId,
    int? cityId,
    int? localityId,
    String? localityType,
    int? stateId,
    String? cityName,
    String? search,
    int? minSalary,
    int? maxSalary,
    String? jobType,
    int? page,
    int? perPage,
    bool clearCategoryId = false,
    bool clearSubcategoryId = false,
    bool clearCityId = false,
    bool clearLocalityId = false,
    bool clearLocalityType = false,
    bool clearStateId = false,
    bool clearCityName = false,
    bool clearSearch = false,
    bool clearMinSalary = false,
    bool clearMaxSalary = false,
    bool clearJobType = false,
  }) {
    return JobsQueryParams(
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      subcategoryId: clearSubcategoryId
          ? null
          : (subcategoryId ?? this.subcategoryId),
      cityId: clearCityId ? null : (cityId ?? this.cityId),
      localityId: clearLocalityId ? null : (localityId ?? this.localityId),
      localityType: clearLocalityType
          ? null
          : (localityType ?? this.localityType),
      stateId: clearStateId ? null : (stateId ?? this.stateId),
      cityName: clearCityName ? null : (cityName ?? this.cityName),
      search: clearSearch ? null : (search ?? this.search),
      minSalary: clearMinSalary ? null : (minSalary ?? this.minSalary),
      maxSalary: clearMaxSalary ? null : (maxSalary ?? this.maxSalary),
      jobType: clearJobType ? null : (jobType ?? this.jobType),
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
    );
  }

  String toEndpoint() {
    final params = <String>[];
    // API: subcategory alone, OR parent_category_id alone — never both
    // with category_id (422). parent_category_id matches create job_category_id.
    if (subcategoryId != null) {
      params.add('subcategory_id=$subcategoryId');
    } else if (categoryId != null) {
      params.add('parent_category_id=$categoryId');
    }
    if (cityId != null) params.add('city_id=$cityId');
    if (localityId != null) params.add('locality_id=$localityId');
    if (stateId != null) params.add('state_id=$stateId');
    if (cityName != null && cityName!.trim().isNotEmpty) {
      params.add('city=${Uri.encodeQueryComponent(cityName!.trim())}');
    }
    if (search != null && search!.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search!.trim())}');
    }
    if (minSalary != null) params.add('min_salary=$minSalary');
    if (maxSalary != null) params.add('max_salary=$maxSalary');
    if (jobType != null && jobType!.isNotEmpty) {
      params.add('job_type=$jobType');
    }
    params.add('page=$page');
    params.add('per_page=$perPage');
    return '/jobs?${params.join('&')}';
  }

  /// GET /jobs/filters — All Jobs + category browse (same pipeline).
  String toFiltersEndpoint() {
    final params = <String>[];
    // Same rules as toEndpoint — avoid 422 from combined category filters.
    if (subcategoryId != null) {
      params.add('subcategory_id=$subcategoryId');
    } else if (categoryId != null) {
      params.add('parent_category_id=$categoryId');
    }
    if (cityId != null) params.add('city_id=$cityId');
    if (localityId != null) params.add('locality_id=$localityId');
    if (cityName != null && cityName!.trim().isNotEmpty) {
      params.add('location=${Uri.encodeQueryComponent(cityName!.trim())}');
    }
    if (search != null && search!.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search!.trim())}');
    }
    if (minSalary != null) params.add('min_salary=$minSalary');
    if (maxSalary != null) params.add('max_salary=$maxSalary');
    if (jobType != null && jobType!.isNotEmpty) {
      params.add('job_type=$jobType');
    }
    params.add('page=$page');
    params.add('per_page=$perPage');
    return '/jobs/filters?${params.join('&')}';
  }

  /// GET /job-categories/{id}/jobs — `id` is a category or subcategory id.
  String toCategoryJobsEndpoint(int id) {
    final params = <String>['page=$page', 'per_page=$perPage'];
    params.addAll(_locationParams());
    if (search != null && search!.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search!.trim())}');
    }
    if (minSalary != null) params.add('min_salary=$minSalary');
    if (maxSalary != null) params.add('max_salary=$maxSalary');
    if (jobType != null && jobType!.isNotEmpty) {
      params.add('job_type=$jobType');
    }
    return '${ApiConfig.categoryJobsEndpoint(id)}?${params.join('&')}';
  }

  /// GET /job-categories/{id}/recommended-jobs (location params only).
  String toRecommendedEndpoint(int id, {int limit = maxRecommendedLimit}) {
    final capped = limit.clamp(1, maxRecommendedLimit);
    final params = <String>['limit=$capped', ..._locationParams()];
    return '${ApiConfig.categoryRecommendedJobsEndpoint(id)}'
        '?${params.join('&')}';
  }

  List<String> _locationParams() {
    final params = <String>[];
    if (cityId != null) params.add('city_id=$cityId');
    if (localityId != null) {
      if (localityType != null && localityType!.trim().isNotEmpty) {
        params.add(
          'locality_type=${Uri.encodeQueryComponent(localityType!.trim())}',
        );
      }
      params.add('locality_id=$localityId');
    }
    return params;
  }
}
