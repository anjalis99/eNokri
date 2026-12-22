import 'package:get/get.dart';

import '../core/session/account_type.dart';

enum JobActivityNotice {
  shortlisted,
  hired,
  rejected,
  applied,
  replied;

  String get title => 'job_notice_${name}_title'.tr;
  String get message => 'job_notice_${name}_message'.tr;

  static JobActivityNotice? fromStatus(String status) => switch (status) {
    'shortlisted' => shortlisted,
    'hired' => hired,
    'rejected' => rejected,
    _ => null,
  };

  static JobActivityNotice? fromPayload(Map data, AccountType recipient) {
    for (final field in ['type', 'notification_type', 'event', 'action_type']) {
      final type = data[field]?.toString().trim().toLowerCase() ?? '';
      if (recipient == AccountType.employer) {
        switch (type) {
          case 'job_applied':
          case 'new_application':
          case 'application_received':
          case 'application_submitted':
          case 'job_application_received':
            return applied;
          case 'user_response':
          case 'candidate_replied':
          case 'application_reply':
            return replied;
        }
        continue;
      }

      final outcome = switch (type) {
        'application_shortlisted' || 'job_application_shortlisted' ||
        'candidate_shortlisted' || 'job_request_shortlisted' => shortlisted,
        'application_hired' || 'job_application_hired' ||
        'candidate_hired' || 'job_request_hired' => hired,
        'application_rejected' || 'job_application_rejected' ||
        'candidate_rejected' || 'job_request_rejected' => rejected,
        'application_status_updated' || 'application_status_changed' ||
        'job_application_status' || 'job_request_status_updated' =>
          fromStatus(
            (data['application_status'] ?? data['status'])
                    ?.toString()
                    .trim()
                    .toLowerCase() ??
                '',
          ),
        _ => null,
      };
      if (outcome != null) return outcome;
    }
    return null;
  }

  String messageWithJob(String jobTitle) {
    final title = jobTitle.trim();
    return title.isEmpty ? message : '$message\n$title';
  }
}
