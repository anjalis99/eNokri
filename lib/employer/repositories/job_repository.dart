import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../network/api_exception.dart';
import '../models/job_model.dart';
import '../models/common_response_model.dart';
import '../utils/helpers.dart';
import 'location_repository.dart';

class JobRepository extends BaseRepository {
  void _logEditFields(String source, dynamic payload) {
    if (!kDebugMode || payload is! Map) return;
    final data = payload['data'] ?? payload;
    if (data is! Map) return;
    final job = data['job'] ?? data;
    if (job is! Map) return;
    final fields = <String, Object?>{};
    for (final key in job.keys) {
      if (const {'id', 'job_id', 'status', 'job_state', 'is_active', 'is_draft'}.contains(key) ||
          RegExp(r'category|cat_id|target|audience', caseSensitive: false)
              .hasMatch(key.toString())) {
        final value = job[key];
        fields[key.toString()] = value is Map
            ? {'id': value['id'], 'name': value['name'], 'value': value['value']}
            : value;
      }
    }
    debugPrint('[JobEdit] $source $fields');
  }

  Future<PaginatedResponseModel<JobModel>> getJobs({
    int page = 1,
    String? tab,
    String? search,
    int? cityId,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.jobs,
        queryParams: {
          'page': page,
          'per_page': perPage,
          if (tab != null) 'tab': tab,
          if (search != null && search.isNotEmpty) 'search': search,
          if (cityId != null) 'city_id': cityId,
        },
      );
      final json = res as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>? ?? {};
      final counts = data['counts'] as Map<String, dynamic>? ?? {};
      final jobsData = data['jobs'] as Map<String, dynamic>? ?? {};
      final items = (jobsData['items'] as List<dynamic>?) ?? [];
      final pagination = jobsData['pagination'] as Map<String, dynamic>? ?? {};
      return PaginatedResponseModel<JobModel>(
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? '',
        data: items
            .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        currentPage: JobModel.toInt(pagination['current_page']) ?? page,
        totalPages: JobModel.toInt(pagination['last_page']) ?? 1,
        totalCount: JobModel.toInt(pagination['total']) ?? items.length,
        extra: {
          'active': JobModel.toInt(counts['active']),
          'inactive': JobModel.toInt(counts['inactive']),
        },
      );
    });
  }

  Future<CommonResponseModel<JobModel>> getJobDetail(String jobId) {
    return safeApiCall(() async {
      final res = await client.get('${ApiConstants.jobDetail}/$jobId');
      _logEditFields('GET /employer/jobs/$jobId', res);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) {
          if (d == null) return null;
          final map = d is Map<String, dynamic>
              ? (d['job'] as Map<String, dynamic>? ?? d)
              : null;
          return map != null ? JobModel.fromJson(map) : null;
        },
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getJobDetails(
    String jobId, {
    String candidateTab = 'applied',
    int page = 1,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        '${ApiConstants.jobs}/$jobId/details',
        queryParams: {
          'candidate_tab': candidateTab,
          'page': page,
          'per_page': perPage,
        },
      );
      _logEditFields('GET /employer/jobs/$jobId/details', res);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  /// The job list and dashboard can return zero even when the detail has a shortlist.
  Future<int?> getShortlistCount(String jobId) async {
    final shortlisted = await _getShortlistCountForTab(jobId, 'shortlisted');
    if (shortlisted != null && shortlisted > 0) return shortlisted;

    final legacy = await _getShortlistCountForTab(jobId, 'under_review');
    return legacy ?? shortlisted;
  }

  Future<int?> _getShortlistCountForTab(String jobId, String tab) async {
    final result = await getJobDetails(jobId, candidateTab: tab, perPage: 1);
    final detail = result.data;
    if (!result.success || detail == null) return null;

    final count = JobModel.shortlistedCountFromDetail(detail);
    if (count > 0) return count;

    final candidates = detail['candidates'];
    if (candidates is! Map) return 0;
    final items = candidates['items'];
    if (items is! List) return 0;
    final matching = items.whereType<Map>().where((item) {
      return Helpers.resolveCandidateStatus(
        Map<String, dynamic>.from(item),
        tab: tab,
      ) == 'shortlisted';
    }).length;
    if (matching == 0) return 0;

    final pagination = candidates['pagination'];
    final total = pagination is Map
        ? JobModel.toInt(pagination['total']) ?? 0
        : 0;
    return total > matching ? total : matching;
  }

  Future<CommonResponseModel<JobModel>> createJob(Map<String, dynamic> data) {
    return safeApiCall(() async {
      _logEditFields('POST /employer/jobs request', data);
      final res = await client.post(ApiConstants.jobs, data: data);
      _logEditFields('POST /employer/jobs response', res);
      final result = CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (response) => _parseSavedJob(response, fallback: data),
      );
      final created = result.data;
      if (!result.success || data['status'] != 'draft' || created == null) {
        return result;
      }

      // Confirm the saved lifecycle before routing the job to its status tab.
      final confirmed = await _confirmPostingStatus(created.id, data, 'draft');
      return _withConfirmedJob(result, confirmed);
    });
  }

  Future<CommonResponseModel<JobModel>> activateDraft(String jobId) =>
      updateJobById(jobId, {'status': 'active', 'is_active': true});

  Future<CommonResponseModel<JobModel>> updateJobById(
      String jobId, Map<String, dynamic> data) {
    return safeApiCall(() async {
      dynamic response;
      try {
        response = await client.post(ApiConstants.updateJobById(jobId), data: data);
      } on ApiException catch (error) {
        // Retry only when the server rejected the route or method.
        if (error.statusCode != 404 && error.statusCode != 405) rethrow;
        response = await client.put('${ApiConstants.updateJob}/$jobId', data: data);
      }
      final result = _parseUpdateResponse(response, data, jobId: jobId);
      final requestedStatus = data['status'];
      if (!result.success ||
          (requestedStatus != 'draft' && requestedStatus != 'active')) {
        return result;
      }

      final confirmed = await _confirmPostingStatus(jobId, data, requestedStatus);
      return _withConfirmedJob(result, confirmed);
    });
  }

  Future<JobModel?> _confirmPostingStatus(
    String jobId,
    Map<String, dynamic> submittedFields,
    String requestedStatus,
  ) async {
    Future<JobModel?> readSavedJob() async {
      try {
        final detail = await client.get('${ApiConstants.jobDetail}/$jobId');
        _logEditFields('GET /employer/jobs/$jobId confirmation', detail);
        if (detail is! Map<String, dynamic>) return null;
        final checked = CommonResponseModel.fromJson(
          detail,
          (job) => _parseSavedJob(
            job,
            fallback: submittedFields,
            requireStatus: true,
            jobId: jobId,
          ),
        );
        return checked.success ? checked.data : null;
      } on ApiException {
        return null;
      }
    }

    final confirmed = await readSavedJob();
    if (confirmed == null || confirmed.postingStatus == requestedStatus) {
      return confirmed;
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return await readSavedJob() ?? confirmed;
  }

  CommonResponseModel<JobModel> _withConfirmedJob(
    CommonResponseModel<JobModel> result,
    JobModel? confirmed,
  ) => CommonResponseModel(
    success: result.success,
    message: result.message,
    data: confirmed,
    statusCode: result.statusCode,
    meta: result.meta,
  );

  CommonResponseModel<JobModel> _parseUpdateResponse(
    dynamic response,
    Map<String, dynamic> submittedFields, {
    String? jobId,
  }) {
    if (response == null || response == '') {
      return const CommonResponseModel(success: true, message: '');
    }
    return CommonResponseModel.fromJson(
      response as Map<String, dynamic>,
      (job) => _parseSavedJob(
        job,
        fallback: submittedFields,
        requireStatus: true,
        jobId: jobId,
      ),
    );
  }

  JobModel? _parseSavedJob(
    dynamic data, {
    Map<String, dynamic>? fallback,
    bool requireStatus = false,
    String? jobId,
  }) {
    if (data is! Map<String, dynamic>) return null;
    final job = data['job'] is Map<String, dynamic>
        ? data['job'] as Map<String, dynamic>
        : data;
    final id = (job['id'] ?? job['job_id'] ?? data['job_id'] ?? jobId)
        ?.toString()
        .trim();
    if (id == null || id.isEmpty || (jobId != null && id != jobId)) return null;
    try {
      final reportedStatus = JobModel.postingStatusFromMap(job);
      if (requireStatus &&
          (reportedStatus == null || JobModel.hasActiveDraftConflict(job))) {
        return null;
      }
      final fields = <String, dynamic>{...?fallback};
      if (requireStatus || reportedStatus != null) {
        fields.remove('is_active');
        fields.remove('status');
      }
      return JobModel.fromJson({...fields, ...job, 'id': id});
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getStates() async {
    return LocationRepository().getStates();
  }

  Future<List<Map<String, dynamic>>> getCities(String stateId) async {
    return LocationRepository().getCities(stateId);
  }

  static List<Map<String, dynamic>>? _categoriesCache;
  static Future<List<Map<String, dynamic>>>? _categoriesInFlight;

  /// Cached categories for fast "+" create-job sheet open.
  static List<Map<String, dynamic>> get cachedCategories =>
      List<Map<String, dynamic>>.from(_categoriesCache ?? const []);

  static bool get hasCachedCategories =>
      _categoriesCache != null && _categoriesCache!.isNotEmpty;

  /// Prefetch in background (home / main) so sheet opens instantly.
  static Future<void> prefetchCategories() async {
    try {
      await JobRepository().getCategories();
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> getCategories({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && hasCachedCategories) return cachedCategories;
    if (_categoriesInFlight != null) {
      return List<Map<String, dynamic>>.from(await _categoriesInFlight!);
    }

    final future = _fetchCategories();
    _categoriesInFlight = future;
    try {
      final cats = await future;
      _categoriesCache = cats;
      return List<Map<String, dynamic>>.from(cats);
    } finally {
      _categoriesInFlight = null;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchCategories() async {
    final [parents, tree] = await Future.wait([
      _fetchEmployerCategories().onError((_, __) => const []),
      _fetchEmployerCategories(tree: true),
    ]);
    final treeById = {
      for (final category in tree)
        category['id'].toString(): normalizeCategoryTree(category),
    };

    return [
      for (final parent in parents)
        {
          ...?treeById.remove(parent['id'].toString()),
          ...parent,
        },
      ...treeById.values,
    ];
  }

  Future<List<Map<String, dynamic>>> _fetchEmployerCategories({
    bool tree = false,
  }) async {
    final response = await client.get(
      ApiConstants.employerCategories,
      queryParams: tree ? {'tree': 1} : null,
    ) as Map<String, dynamic>;
    final data = response['data'] as Map<String, dynamic>;
    final categories = data[tree ? 'categories' : 'items'] as List<dynamic>;
    return categories.whereType<Map<String, dynamic>>().toList();
  }

  /// Ensures nested subs are always under `subcategories` (API may use
  /// `children` / `sub_categories`). Used so create-job can show optional
  /// subcategory when admin has configured them for a category.
  static Map<String, dynamic> normalizeCategoryTree(Map<String, dynamic> cat) {
    final raw =
        cat['subcategories'] ?? cat['children'] ?? cat['sub_categories'];
    final List<Map<String, dynamic>> subs;
    if (raw is List) {
      subs = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((s) {
            final id = s['id'];
            final name = s['name']?.toString().trim() ?? '';
            final hasId = id is int
                ? id > 0
                : (int.tryParse(id?.toString() ?? '') ?? 0) > 0;
            return hasId && name.isNotEmpty;
          })
          .toList();
    } else {
      subs = const [];
    }
    cat['subcategories'] = subs;
    return cat;
  }

  Future<CommonResponseModel<JobModel>> updateJob(
      String jobId, Map<String, dynamic> data) {
    return safeApiCall(() async {
      final res = await client.put('${ApiConstants.updateJob}/$jobId', data: data);
      return _parseUpdateResponse(res, data);
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> toggleJobStatus(
      String jobId, bool isActive) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.toggleJobStatus(jobId),
        data: {'is_active': isActive},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> duplicateJobById(String jobId) {
    return safeApiCall(() async {
      final res = await client.post(ApiConstants.duplicateJobById(jobId));
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<void>> deleteJob(String jobId) {
    return safeApiCall(() async {
      final res = await client.delete('${ApiConstants.deleteJob}/$jobId');
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (_) => null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getMetaData(
      String endpoint) {
    return safeApiCall(() async {
      final res = await client.get(endpoint);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> uploadJobFile(
      String path, FormData formData) {
    return safeApiCall(() async {
      final res = await client.upload(path, formData: formData);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> applyFilter({
    String? tab,
    String? location,
    int? categoryId,
    int? minSalary,
    int? maxSalary,
    String? jobType,
    bool includeOptions = false,
    int page = 1,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.applyFilter,
        queryParams: {
          'page': page,
          'per_page': perPage,
          if (includeOptions) 'include_options': 1,
          if (tab != null && tab.isNotEmpty) 'tab': tab,
          if (location != null && location.isNotEmpty) 'location': location,
          if (categoryId != null) 'category_id': categoryId,
          if (minSalary != null) 'min_salary': minSalary,
          if (maxSalary != null) 'max_salary': maxSalary,
          if (jobType != null && jobType.isNotEmpty) 'job_type': jobType,
        },
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }
}
