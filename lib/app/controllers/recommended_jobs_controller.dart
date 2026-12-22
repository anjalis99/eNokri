import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../data/job_model.dart';
import '../data/jobs_fetcher.dart';
import '../data/jobs_query_params.dart';
import '../data/jobs_response_parser.dart';
import '../routes/app_pages.dart';
import '../services/analytics_logger.dart';
import '../utils/app_utils.dart';

/// "See all" recommendations — GET /job-categories/{id}/recommended-jobs.
class RecommendedJobsController extends GetxController {
  RecommendedJobsController({JobsFetcher? fetcher, Map<String, dynamic>? args})
    : _fetch = fetcher ?? JobsFetch.authThenGuest,
      _args = args;

  final JobsFetcher _fetch;
  final Map<String, dynamic>? _args;

  final RxList<JobModel> jobs = <JobModel>[].obs;
  final RxString basedOn = ''.obs;
  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;

  int? _categoryId;
  JobsQueryParams _query = const JobsQueryParams();

  /// Completes after the first load triggered by [onInit].
  late final Future<void> ready;

  @override
  void onInit() {
    super.onInit();
    final args = _args ?? Get.arguments;
    if (args is Map) {
      _categoryId = _readInt(args['categoryId']);
      basedOn.value = args['basedOn']?.toString() ?? '';
      final localityId = _readInt(args['localityId']);
      _query = JobsQueryParams(
        cityId: _readInt(args['cityId']),
        localityId: localityId,
        localityType: localityId == null
            ? null
            : args['localityType']?.toString(),
      );
    }
    ready = fetch();
  }

  int? _readInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  Future<void> fetch() async {
    final id = _categoryId;
    if (id == null) {
      jobs.clear();
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    try {
      final endpoint = _query.toRecommendedEndpoint(
        id,
        limit: JobsQueryParams.maxRecommendedLimit,
      );
      debugPrint('[RecommendedJobs] GET $endpoint');
      final response = await _fetch(endpoint);
      if (JobsResponseParser.isOk(response)) {
        final page = JobsResponseParser.parseRecommendedPage(response);
        jobs.assignAll(page.jobs);
        if (page.meta.basedOn.isNotEmpty) basedOn.value = page.meta.basedOn;
      } else {
        jobs.clear();
        errorMessage.value =
            JobsResponseParser.errorMessage(response) ?? 'jobs_load_failed'.tr;
        hasError.value = true;
      }
    } catch (e) {
      jobs.clear();
      errorMessage.value = AppUtils.sanitizeErrorMessage(e.toString());
      hasError.value = true;
      debugPrint('[RecommendedJobs] error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void onJobTap(JobModel job) {
    AnalyticsLogger.recommendedJobClick(job, sourceCategoryId: _categoryId);
    Get.toNamed(Routes.jobDetail, arguments: job);
  }
}
