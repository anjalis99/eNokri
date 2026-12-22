import 'package:flutter/foundation.dart';

import '../data/job_model.dart';
import '../utils/app_constants.dart';

/// Single hook for product analytics events; no SDK is wired yet, so events
/// are only printed in debug builds when logging is enabled.
class AnalyticsLogger {
  static void log(String event, Map<String, Object?> params) {
    if (!AppConstants.enableAnalytics && !AppConstants.enableLogging) return;
    debugPrint('[Analytics] $event $params');
  }

  static void recommendedJobClick(JobModel job, {int? sourceCategoryId}) {
    log('recommended_job_click', {
      'job_id': job.id,
      'reason': job.recommendation?.reason,
      'source_category_id': sourceCategoryId,
    });
  }
}
