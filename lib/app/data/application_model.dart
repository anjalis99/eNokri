import '../../shared/rejection_reason.dart';
import '../utils/application_status_utils.dart';
import 'job_model.dart';
import 'messaging_model.dart';

typedef HiredJobDetails = ({String? mobile, String location});

class ApplicationModel {
  final int id;
  final int jobId;
  final String jobTitle;
  final String employerName;
  final String? employerMobile;
  final String fullName;
  final String mobile;
  final String dateOfBirth;
  final String dateOfBirthDisplay;
  final String description;
  final String? resumeUrl;
  final bool hasResume;
  final String status;
  final String statusLabel;
  final String? rejectionReason;
  final String appliedAt;
  final String appliedAtDisplay;
  final JobModel job;
  final String? companyLogo;
  final MessagingModel? messaging;

  const ApplicationModel({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.employerName,
    this.employerMobile,
    required this.fullName,
    required this.mobile,
    required this.dateOfBirth,
    required this.dateOfBirthDisplay,
    required this.description,
    this.resumeUrl,
    required this.hasResume,
    required this.status,
    required this.statusLabel,
    this.rejectionReason,
    required this.appliedAt,
    required this.appliedAtDisplay,
    required this.job,
    this.companyLogo,
    this.messaging,
  });

  static String? employerMobileFromJson(Map json) {
    Map fields(Object? value) => value is Map ? value : const {};
    final application = fields(json['application']);
    final action = fields(json['employer_action'] ?? application['employer_action']);
    final job = fields(json['job']);
    final jobApplication = fields(job['application']);
    final jobAction = fields(jobApplication['employer_action'] ?? job['employer_action']);
    final hiredBy = [
      fields(json['hired_by']),
      fields(application['hired_by']),
      fields(action['hired_by']),
      fields(job['hired_by']),
      fields(jobApplication['hired_by']),
      fields(jobAction['hired_by']),
    ];
    Iterable<Object?> numbers(Map contact) sync* {
      for (final key in ['hr_mobile', 'hr_mobile_display', 'mobile', 'phone', 'contact_phone', 'contact_number']) {
        yield contact[key];
      }
    }

    for (final raw in [
      // The seeker endpoint supplies this application-specific hiring contact.
      fields(json['hired_by'])['mobile'],
      for (final person in hiredBy) ...numbers(person),
      action['hired_by_mobile'],
      jobAction['hired_by_mobile'],
      ...numbers(fields(action['employer_contact'])),
      ...numbers(fields(jobAction['employer_contact'])),
      json['hired_by_mobile'],
      json['employer_mobile'],
      json['employer_phone'],
      json['hr_mobile'],
      json['hr_mobile_display'],
      ...numbers(fields(json['employer_contact'])),
      ...numbers(fields(application['employer_contact'])),
      ...numbers(fields(job['employer_contact'])),
      application['employer_mobile'],
      application['employer_phone'],
      jobApplication['employer_mobile'],
      jobApplication['employer_phone'],
      job['employer_mobile'],
      job['employer_phone'],
      ...numbers(fields(json['employer_summary'])),
      ...numbers(fields(application['employer_summary'])),
      ...numbers(fields(job['employer_summary'])),
      ...numbers(fields(json['employer'])),
      ...numbers(fields(job['employer'])),
    ]) {
      if (raw is! String && raw is! int) continue;
      final value = raw.toString().trim();
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      if (RegExp(r'^\+?[0-9(). -]+$').hasMatch(value) &&
          digits.length >= 7 && digits.length <= 15 &&
          digits.contains(RegExp(r'[1-9]'))) {
        return value;
      }
    }
    return null;
  }

  static HiredJobDetails? hiredJobDetailsFromResponse(Object? response) {
    if (response is! Map || response['success'] != true) return null;
    final data = response['data'];
    if (data is! Map) return null;
    final job = data['job'];
    final location = job is Map ? JobModel.locationFromJson(job) : '';
    return (
      mobile: employerMobileFromJson(data),
      location: location.isNotEmpty ? location : JobModel.locationFromJson(data),
    );
  }

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    final employerSummary = json['employer_summary'] as Map<String, dynamic>?;
    final jobJson = json['job'] as Map<String, dynamic>? ?? {};
    final messagingJson = json['messaging'] as Map<String, dynamic>?;
    final parsedStatus = ApplicationStatusUtils.fromJson(json);
    return ApplicationModel(
      id: json['id'] is num
          ? (json['id'] as num).toInt()
          : int.tryParse(json['id'].toString()) ?? 0,
      jobId: int.tryParse(json['job_id'].toString()) ??
          int.tryParse(jobJson['id'].toString()) ??
          0,
      jobTitle: json['job_title'] as String? ?? '',
      employerName: json['employer_name'] as String? ?? '',
      employerMobile: parsedStatus.status == 'hired'
          ? employerMobileFromJson(json)
          : null,
      fullName: json['full_name'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      dateOfBirth: json['date_of_birth'] as String? ?? '',
      dateOfBirthDisplay: json['date_of_birth_display'] as String? ?? '',
      description: json['description'] as String? ?? '',
      resumeUrl: json['resume'] as String?,
      hasResume: json['has_resume'] as bool? ?? false,
      status: parsedStatus.status,
      statusLabel: parsedStatus.label,
      rejectionReason: parsedStatus.status == 'rejected'
          ? rejectionReasonFromJson(json, allowGenericReason: true)
          : null,
      appliedAt: json['applied_at'] as String? ?? '',
      appliedAtDisplay: json['applied_at_display'] as String? ?? '',
      job: JobModel.fromJson({
        ...jobJson,
        if (JobModel.locationFromJson(jobJson).isEmpty)
          'location_display': JobModel.locationFromJson(json),
      }),
      companyLogo: employerSummary?['company_logo'] as String?,
      messaging:
          messagingJson != null ? MessagingModel.fromJson(messagingJson) : null,
    );
  }
}
