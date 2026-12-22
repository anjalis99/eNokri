import 'experience_level_model.dart';

class JobPreferencesModel {
  final int? experienceYears;
  final int? expectedSalary;
  final String? preferredJobType;
  final String? preferredLocation;
  final String? bio;
  final String? resume;
  final String? experienceLevel;
  final List<ExperienceLevelOption> experienceLevelOptions;
  final ExperienceLevelPrompt? experienceLevelPrompt;
  final bool requiresWorkExperience;
  final bool skipsWorkExperience;

  JobPreferencesModel({
    this.experienceYears,
    this.expectedSalary,
    this.preferredJobType,
    this.preferredLocation,
    this.bio,
    this.resume,
    this.experienceLevel,
    this.experienceLevelOptions = const [],
    this.experienceLevelPrompt,
    this.requiresWorkExperience = false,
    this.skipsWorkExperience = false,
  });

  bool get isFresher =>
      experienceLevel == ExperienceLevelData.fresher || skipsWorkExperience;

  bool get isExperienced =>
      experienceLevel == ExperienceLevelData.experienced ||
      requiresWorkExperience;

  factory JobPreferencesModel.fromJson(Map<String, dynamic> json) {
    final levelData = ExperienceLevelData.fromJson(json);
    return JobPreferencesModel(
      experienceYears: json['experience_years'] != null
          ? (json['experience_years'] as num).toInt()
          : null,
      expectedSalary: json['expected_salary'] != null
          ? (json['expected_salary'] as num).toInt()
          : null,
      preferredJobType: json['preferred_job_type'] as String?,
      preferredLocation: json['preferred_location'] as String?,
      bio: json['bio'] as String?,
      resume: json['resume'] as String?,
      experienceLevel: levelData.experienceLevel,
      experienceLevelOptions: levelData.options,
      experienceLevelPrompt: levelData.prompt,
      requiresWorkExperience: levelData.requiresWorkExperience,
      skipsWorkExperience: levelData.skipsWorkExperience,
    );
  }
}
