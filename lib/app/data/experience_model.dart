class ExperienceModel {
  final int id;
  final String companyName;
  final String jobTitle;
  final String startedAt;
  final String? endedAt;
  final bool isCurrent;
  final String durationLabel;
  final String responsibility;

  ExperienceModel({
    required this.id,
    required this.companyName,
    required this.jobTitle,
    required this.startedAt,
    this.endedAt,
    required this.isCurrent,
    required this.durationLabel,
    required this.responsibility,
  });

  factory ExperienceModel.fromJson(Map<String, dynamic> json) {
    return ExperienceModel(
      id: (json['id'] as num).toInt(),
      companyName: json['company_name']?.toString() ?? '',
      jobTitle: json['job_title']?.toString() ??
          json['designation']?.toString() ??
          '',
      startedAt: json['started_at']?.toString() ?? '',
      endedAt: json['ended_at']?.toString(),
      isCurrent: json['is_current'] == true,
      durationLabel: json['duration_label']?.toString() ?? '',
      responsibility: json['responsibility']?.toString() ?? '',
    );
  }
}

