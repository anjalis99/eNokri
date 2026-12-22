import '../../shared/rejection_reason.dart';
import '../utils/job_request_format_utils.dart';
import '../utils/application_status_utils.dart';
import 'employer_details.dart';

class JobRequestModel {
  final int id;
  final String status;
  final String statusLabel;
  final String? rejectionReason;
  final String description;
  final String fullName;
  final String mobile;
  final String dateOfBirth;
  final String dateOfBirthDisplay;
  final String categoryName;
  final String cityName;
  final String localityName;
  final String localityType;
  final String createdAt;
  final String createdAtDisplay;
  final bool canCancel;
  final EmployerDetails? employerDetails;

  bool get isRejected => status.trim().toLowerCase() == 'rejected';

  bool get canViewEmployerDetails =>
      status.toLowerCase() == 'shortlisted' || status.toLowerCase() == 'hired';

  const JobRequestModel({
    required this.id,
    required this.status,
    required this.statusLabel,
    this.rejectionReason,
    required this.description,
    required this.fullName,
    required this.mobile,
    required this.dateOfBirth,
    required this.dateOfBirthDisplay,
    required this.categoryName,
    required this.cityName,
    required this.localityName,
    required this.localityType,
    required this.createdAt,
    required this.createdAtDisplay,
    required this.canCancel,
    this.employerDetails,
  });

  static String _nestedName(Map<String, dynamic>? map, [String fallback = '']) {
    if (map == null) return fallback;
    final name = map['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    final label = map['label']?.toString().trim();
    if (label != null && label.isNotEmpty) return label;
    return fallback;
  }

  factory JobRequestModel.fromJson(Map<String, dynamic> json) {
    final categoryMap = json['job_category'] as Map<String, dynamic>? ??
        json['category'] as Map<String, dynamic>?;
    final cityMap = json['city'] as Map<String, dynamic>?;
    final localityMap = json['locality'] as Map<String, dynamic>?;

    final parsed = ApplicationStatusUtils.fromJobRequest(json);
    final status = parsed.status.isNotEmpty
        ? parsed.status
        : (json['status']?.toString() ?? '');
    final statusLabel = parsed.label.trim();
    final normalizedStatus = status.toLowerCase();
    final canViewEmployer = normalizedStatus == 'shortlisted' ||
        normalizedStatus == 'hired';
    final employerAction = json['employer_action'];
    final action = employerAction is Map
        ? Map<String, dynamic>.from(employerAction)
        : const <String, dynamic>{};
    final employerData = json['employer_details'] ??
        json['shortlisted_employer'] ??
        json['hired_employer_details'] ??
        json['hired_employer'] ??
        json['hired_by'] ??
        json['shortlisted_by'] ??
        action['employer'] ??
        json['employer'];
    final companyData = json['company'];
    final employerMap = employerData is Map
        ? Map<String, dynamic>.from(employerData)
        : <String, dynamic>{};
    if (companyData is Map && employerMap['company'] == null) {
      employerMap['company'] = companyData;
    }
    final details = EmployerDetails.fromJson(employerMap);

    final rawId = json['id'];
    return JobRequestModel(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
      status: status,
      statusLabel: statusLabel.isNotEmpty
          ? statusLabel
          : status.replaceAll('_', ' '),
      rejectionReason: normalizedStatus == 'rejected'
          ? rejectionReasonFromJson(json, allowGenericReason: true)
          : null,
      description: json['description']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      dateOfBirth: json['date_of_birth']?.toString() ?? '',
      dateOfBirthDisplay:
          json['date_of_birth_display']?.toString() ??
          json['date_of_birth']?.toString() ??
          '',
      categoryName: _nestedName(
        categoryMap,
        json['category_name']?.toString() ?? '',
      ),
      cityName: _nestedName(cityMap, json['city_name']?.toString() ?? ''),
      localityName: _nestedName(
        localityMap,
        json['locality_name']?.toString() ?? '',
      ),
      localityType: json['locality_type']?.toString() ??
          localityMap?['type']?.toString() ??
          '',
      createdAt: json['created_at']?.toString() ??
          json['submitted_at']?.toString() ??
          '',
      createdAtDisplay: json['created_at_display']?.toString() ??
          json['submitted_at_display']?.toString() ??
          json['created_at']?.toString() ??
          '',
      canCancel: json['can_cancel'] as bool? ??
          normalizedStatus == 'active' ||
              normalizedStatus == 'pending' ||
              normalizedStatus == 'open',
      employerDetails: canViewEmployer && details.hasAnyInformation
          ? details
          : null,
    );
  }

  String get locationLabel {
    final parts = <String>[
      if (localityName.isNotEmpty) localityName,
      if (cityName.isNotEmpty) cityName,
    ];
    return parts.join(', ');
  }

  String get formattedSubmittedAt => JobRequestFormatUtils.formatSubmittedAt(
        createdAtDisplay,
        createdAt,
      );

  String get formattedDob => JobRequestFormatUtils.formatDateOnly(
        dateOfBirthDisplay,
        dateOfBirth,
      );
}
