import 'job_model.dart';
import 'job_recommendation.dart';

/// Parses list responses from GET /jobs/filters (and similar job list APIs).
class JobsResponseParser {
  static bool isOk(dynamic response) {
    if (response is! Map) return false;
    if (response['success'] == false) return false;
    return response['success'] == true || response['data'] != null;
  }

  static List<JobModel> parseItems(dynamic response) {
    return _toJobs(parseRawItems(response));
  }

  static List<Map<String, dynamic>> parseRawItems(dynamic response) {
    if (response is! Map) return [];
    final data = response['data'];
    if (data is! Map) return [];

    // Prefer a non-empty list: some payloads send items: [] and jobs: [...].
    final items = _asMapList(data['items']);
    if (items.isNotEmpty) return items;
    final jobs = _asMapList(data['jobs']);
    if (jobs.isNotEmpty) return jobs;
    return _asMapList(data['results']);
  }

  /// `data.recommended_jobs` from GET /job-categories/{id}/jobs (page 1 only).
  static List<JobModel> parseRecommended(dynamic response) {
    if (response is! Map) return [];
    final data = response['data'];
    if (data is! Map) return [];
    return _toJobs(_asMapList(data['recommended_jobs']));
  }

  /// `data.recommended_meta` from GET /job-categories/{id}/jobs.
  static RecommendedMeta? parseRecommendedMeta(dynamic response) {
    if (response is! Map) return null;
    final data = response['data'];
    if (data is! Map) return null;
    return RecommendedMeta.fromJson(data['recommended_meta']);
  }

  /// GET /job-categories/{id}/recommended-jobs →
  /// `{ based_on: {...}, count, jobs: [...] }`.
  static ({List<JobModel> jobs, RecommendedMeta meta}) parseRecommendedPage(
    dynamic response,
  ) {
    final data = response is Map ? response['data'] : null;
    if (data is! Map) {
      return (jobs: const <JobModel>[], meta: const RecommendedMeta());
    }
    final jobs = _toJobs(_asMapList(data['jobs']));
    final rawCount = data['count'];
    return (
      jobs: jobs,
      meta: RecommendedMeta(
        basedOn: RecommendedMeta.basedOnName(data['based_on']),
        count: rawCount is num ? rawCount.toInt() : jobs.length,
      ),
    );
  }

  static List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return [];
    final parsed = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is Map) {
        parsed.add(Map<String, dynamic>.from(item));
      }
    }
    return parsed;
  }

  static List<JobModel> _toJobs(List<Map<String, dynamic>> items) {
    return items
        .map((item) {
          try {
            return JobModel.fromJson(item);
          } catch (_) {
            return null;
          }
        })
        .whereType<JobModel>()
        .where((job) => job.applicationAvailability != JobApplicationAvailability.filled)
        .toList();
  }

  static Map<String, dynamic>? parsePagination(dynamic response) {
    if (response is! Map) return null;
    final data = response['data'];
    if (data is Map) {
      final fromData = _asStringMap(data['pagination'] ?? data['meta']);
      if (fromData != null) return fromData;
    }
    return _asStringMap(response['pagination'] ?? response['meta']);
  }

  static Map<String, dynamic>? _asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static int? asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  /// Whether another page should be requested after [page].
  static bool hasMorePages(
    Map<String, dynamic>? pagination, {
    required int page,
    required int receivedCount,
    required int perPage,
  }) {
    if (pagination != null) {
      final flag = pagination['has_more'];
      if (flag is bool) return flag;
      if (flag == 1 || flag == '1' || flag == 'true') return true;
      if (flag == 0 || flag == '0' || flag == 'false') return false;
      final current = asInt(pagination['current_page']) ?? page;
      final last =
          asInt(pagination['last_page']) ?? asInt(pagination['total_pages']);
      if (last != null) return current < last;
      final total = asInt(pagination['total']);
      if (total != null && perPage > 0) return page * perPage < total;
    }
    return receivedCount >= perPage;
  }

  static String? errorMessage(dynamic response) {
    if (response is! Map) return null;
    return response['message']?.toString() ?? response['error']?.toString();
  }
}
