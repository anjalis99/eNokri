import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/job_category_model.dart';
import '../data/job_model.dart';
import '../data/jobs_query_params.dart';
import '../data/jobs_response_parser.dart';

/// Shared loader for GET /job-categories so Home, Need Work, Filter, etc.
/// all show the same admin-configured tree.
class JobCategoriesLoader {
  JobCategoriesLoader._();

  static List<JobCategory>? _cache;
  static Future<List<JobCategory>>? _inFlight;

  static List<JobCategory> get cached =>
      _cache == null ? const [] : List<JobCategory>.from(_cache!);

  static void clearCache() {
    _cache = null;
    _inFlight = null;
  }

  /// Guest-first fetch (auth can return success + empty for some tokens).
  static Future<List<JobCategory>> load({bool forceRefresh = false}) async {
    final inFlight = _inFlight;
    if (inFlight != null) {
      return List<JobCategory>.from(await inFlight);
    }
    final cached = _cache;
    if (!forceRefresh && cached != null) return List<JobCategory>.from(cached);

    final future = _fetchAll().then((fresh) => fresh.isEmpty
        ? _cache ?? const <JobCategory>[]
        : fresh);
    _inFlight = future;
    try {
      final list = await future;
      if (identical(_inFlight, future) && list.isNotEmpty) _cache = list;
      return List<JobCategory>.from(list);
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  /// Home categories with jobs visible to the seeker in the selected city.
  static Future<List<JobCategory>> loadForCity(
    int cityId, {
    ApiService? apiService,
  }) async {
    final api = apiService ?? ApiService();
    final response = await api
        .get(ApiConfig.jobCategoriesEndpoint)
        .timeout(const Duration(seconds: 20));
    if (!isSuccess(response)) {
      throw StateError('Could not load job categories for city $cityId');
    }

    // The public tree can omit a newly configured category even after its
    // first job is published. The job-request catalog contains the full tree.
    final byId = <int, JobCategory>{
      for (final category in _parseCategories(extractMaps(response)))
        category.id: category,
    };
    try {
      final catalog = await api
          .get(ApiConfig.employerCategoriesEndpoint)
          .timeout(const Duration(seconds: 20));
      for (final category in parse(catalog)) {
        byId.putIfAbsent(category.id, () => category);
      }
    } catch (error) {
      debugPrint('[JobCategories] full catalog unavailable: $error');
    }
    // Counts can lag behind newly published jobs or include other cities.
    final candidates = byId.values.toList();

    final available = <JobCategory>[];
    // Limit concurrent requests while checking the actual category listings.
    const batchSize = 4;
    for (var start = 0; start < candidates.length; start += batchSize) {
      final checked = await Future.wait(
        candidates.skip(start).take(batchSize).map((category) async {
          final hasJobs = await _hasAvailableJobs(api, category.id, cityId);
          return hasJobs ? category : null;
        }),
      );
      available.addAll(checked.whereType<JobCategory>());
    }
    return available;
  }

  static Future<bool> _hasAvailableJobs(
    ApiService api,
    int categoryId,
    int cityId,
  ) async {
    const perPage = 20;
    for (var page = 1; ; page++) {
      final endpoint = JobsQueryParams(
        categoryId: categoryId,
        cityId: cityId,
        page: page,
        perPage: perPage,
      ).toFiltersEndpoint();
      final response = await api.getAuth(endpoint).timeout(
        const Duration(seconds: 20),
      );
      if (!JobsResponseParser.isOk(response)) {
        throw StateError('Could not check listings for category $categoryId');
      }
      if (JobsResponseParser.parseRawItems(response).any((raw) {
        final job = JobModel.fromJson(raw);
        final city = raw['city'];
        final listedCityId = int.tryParse(
          (raw['city_id'] ?? (city is Map ? city['id'] : null))?.toString() ?? '',
        );
        return (listedCityId == null || listedCityId == cityId) &&
            (job.applicationAvailability == null ||
                job.applicationAvailability == JobApplicationAvailability.open);
      })) {
        return true;
      }

      final hasMore = JobsResponseParser.hasMorePages(
        JobsResponseParser.parsePagination(response),
        page: page,
        receivedCount: JobsResponseParser.parseRawItems(response).length,
        perPage: perPage,
      );
      if (!hasMore) return false;
    }
  }

  static Future<List<JobCategory>> _fetchAll() async {
    const endpoints = <String>[
      ApiConfig.jobCategoriesEndpoint,
      '/job-categories?tree=1&status=active',
      '/job-categories',
    ];

    var parsed = <JobCategory>[];
    for (final endpoint in endpoints) {
      parsed = await _loadFrom(endpoint, useAuth: false);
      if (parsed.isNotEmpty) break;
      parsed = await _loadFrom(endpoint, useAuth: true);
      if (parsed.isNotEmpty) break;
    }

    if (parsed.isEmpty) {
      parsed = await _loadViaHttp(ApiConfig.jobCategoriesEndpoint);
    }

    debugPrint('[JobCategories] loaded: ${parsed.length}');
    return parsed;
  }

  static Future<List<JobCategory>> _loadFrom(
    String endpoint, {
    required bool useAuth,
  }) async {
    dynamic response;
    try {
      final api = ApiService();
      final future = useAuth ? api.getAuth(endpoint) : api.get(endpoint);
      response = await future.timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint(
        '[JobCategories] ${useAuth ? "auth" : "guest"} $endpoint error: $e',
      );
      return const [];
    }
    final parsed = parse(response);
    debugPrint(
      '[JobCategories] ${useAuth ? "auth" : "guest"} $endpoint → '
      'success=${isSuccess(response)} count=${parsed.length}',
    );
    return parsed;
  }

  static Future<List<JobCategory>> _loadViaHttp(String endpoint) async {
    try {
      final uri = Uri.parse('${ApiConfig().baseUrl}$endpoint');
      final res = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        debugPrint('[JobCategories] http ${res.statusCode}');
        return const [];
      }
      final parsed = parse(jsonDecode(res.body));
      debugPrint('[JobCategories] http $endpoint → count=${parsed.length}');
      return parsed;
    } catch (e) {
      debugPrint('[JobCategories] http error: $e');
      return const [];
    }
  }

  static bool isSuccess(dynamic response) {
    if (response is! Map) return false;
    final s = response['success'];
    return s == true || s == 1 || s == 'true' || s == '1';
  }

  static List<JobCategory> parse(dynamic response) {
    if (response == null) return const [];
    if (response is Map &&
        response.containsKey('success') &&
        !isSuccess(response)) {
      return const [];
    }

    return _parseCategories(extractMaps(response));
  }

  static List<JobCategory> _parseCategories(
    Iterable<Map<String, dynamic>> categories,
  ) {
    return categories
        .map((e) {
          try {
            return JobCategory.fromJson(e);
          } catch (err) {
            debugPrint('[JobCategories] skip parse: $err');
            return null;
          }
        })
        .whereType<JobCategory>()
        .where((c) => c.id > 0 && c.name.trim().isNotEmpty)
        .toList();
  }

  static List<Map<String, dynamic>> extractMaps(dynamic response) {
    if (response is! Map) return const [];
    final map = Map<String, dynamic>.from(response);

    List? asList(dynamic v) => v is List ? v : null;

    List? candidates;
    final data = map['data'];
    if (data is Map) {
      final d = Map<String, dynamic>.from(data);
      candidates = asList(d['categories']) ??
          asList(d['items']) ??
          asList(d['data']) ??
          asList(d['job_categories']);
    } else if (data is List) {
      candidates = data;
    }
    candidates ??= asList(map['categories']) ?? asList(map['items']);

    if (candidates == null) return const [];
    return candidates
        .where((e) => e is Map)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
