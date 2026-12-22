import '../data/api_config.dart';

import '../data/api_service.dart';

import '../data/experience_level_model.dart';

import '../data/job_preferences_model.dart';

import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/location_sync.dart';



class ProfileCompletionResult {

  final bool isComplete;

  final List<String> missingSectionKeys;

  final Map<String, List<String>> missingFieldsBySection;

  final int completedCount;

  final int totalSections;



  const ProfileCompletionResult({

    required this.isComplete,

    required this.missingSectionKeys,

    this.missingFieldsBySection = const {},

    required this.completedCount,

    required this.totalSections,

  });



  int get percentComplete {

    if (totalSections <= 0) return 100;

    return ((completedCount / totalSections) * 100).round().clamp(0, 100);

  }



  /// First incomplete section route, or null if complete.

  String? get firstMissingRoute {

    if (missingSectionKeys.isEmpty) return null;

    return routeForSection(missingSectionKeys.first);

  }



  List<String> missingFieldsFor(String sectionKey) =>

      missingFieldsBySection[sectionKey] ?? const [];



  static String? routeForSection(String sectionKey) {

    switch (sectionKey) {

      case 'personal_information_menu':

        return Routes.personalInfo;

      case 'work_experience_menu':

        return Routes.workExperience;

      case 'job_preferences_menu':

        return Routes.jobPreferences;

      case 'education_menu':

        return Routes.education;

      case 'skills_menu':

        return Routes.skills;

      default:

        return Routes.account;

    }

  }

}



class ProfileCompletionService {

  /// Sections required for educated users before apply / job request.

  static const List<String> educatedSections = [

    'personal_information_menu',

    'education_menu',

    'skills_menu',

    'job_preferences_menu',

    'work_experience_menu',

  ];



  static List<String> sectionsFor({

    required bool skipsWorkExperience,

    bool levelKnown = true,

  }) {

    if (skipsWorkExperience || !levelKnown) {

      return educatedSections

          .where((s) => s != 'work_experience_menu')

          .toList();

    }

    return List<String>.from(educatedSections);

  }



  static Future<ProfileCompletionResult> check(ApiService api) async {

    final userType = UserStorage().userType.toLowerCase();

    if (userType != 'educated') {

      return ProfileCompletionResult(

        isComplete: true,

        missingSectionKeys: const [],

        completedCount: educatedSections.length,

        totalSections: educatedSections.length,

      );

    }



    final missing = <String>[];

    final missingFields = <String, List<String>>{};

    var skipsWorkExperience = UserStorage().isFresher;

    JobPreferencesModel? prefsModel;

    dynamic eduRes;

    dynamic skillsRes;

    dynamic workRes;



    try {

      final profileRes = await api.getWithAuth(ApiConfig.profileEndpoint);

      if (profileRes != null && profileRes['success'] == true) {

        final data = profileRes['data'];

        if (data is Map) {

          LocationSync.mergeAuthOrProfileResponse(

            Map<dynamic, dynamic>.from(data),

          );

        }

        final levelFromProfile =

            ExperienceLevelData.fromResponseData(profileRes['data']) ??

                ExperienceLevelData.fromResponseData(

                  data is Map ? data['user'] : null,

                );

        if (levelFromProfile?.experienceLevel != null) {

          UserStorage()

              .updateExperienceLevel(levelFromProfile!.experienceLevel!);

          skipsWorkExperience = levelFromProfile.skipsWorkExperience ||

              levelFromProfile.isFresher;

        }

      }

    } catch (_) {}



    final storage = UserStorage();

    final personalMissing = _missingPersonalFields(storage);

    if (personalMissing.isNotEmpty) {

      missing.add('personal_information_menu');

      missingFields['personal_information_menu'] = personalMissing;

    }



    try {

      eduRes = await api.getWithAuth(ApiConfig.educationEndpoint);

      final eduMissing = _missingEducationFields(eduRes);

      if (eduMissing.isNotEmpty) {

        missing.add('education_menu');

        missingFields['education_menu'] = eduMissing;

      }

      final levelFromEdu =

          ExperienceLevelData.fromResponseData(eduRes is Map ? eduRes['data'] : null);

      if (levelFromEdu?.experienceLevel != null) {

        UserStorage().updateExperienceLevel(levelFromEdu!.experienceLevel!);

        skipsWorkExperience =

            levelFromEdu.skipsWorkExperience || levelFromEdu.isFresher;

      }

    } catch (_) {

      missing.add('education_menu');

      missingFields['education_menu'] = const [

        'highest_qualification',

        'course_name',

        'university_board',

        'passing_year',

      ];

    }



    try {

      skillsRes = await api.getWithAuth(ApiConfig.profileSkillsEndpoint);

      if (!_hasSkills(skillsRes)) {

        missing.add('skills_menu');

        missingFields['skills_menu'] = const ['skills_menu'];

      }

    } catch (_) {

      missing.add('skills_menu');

      missingFields['skills_menu'] = const ['skills_menu'];

    }



    try {

      final prefsRes = await api.getWithAuth(ApiConfig.jobPreferencesEndpoint);

      if (prefsRes is Map && prefsRes['success'] == true) {

        final data = prefsRes['data'] as Map<String, dynamic>? ?? {};

        prefsModel = JobPreferencesModel.fromJson(data);

        if (prefsModel.experienceLevel != null &&

            prefsModel.experienceLevel!.isNotEmpty) {

          UserStorage().updateExperienceLevel(prefsModel.experienceLevel!);

        }

        skipsWorkExperience =

            prefsModel.skipsWorkExperience || prefsModel.isFresher;

      }

      final prefsMissing = _missingJobPreferenceFields(prefsModel);

      if (prefsMissing.isNotEmpty) {

        missing.add('job_preferences_menu');

        missingFields['job_preferences_menu'] = prefsMissing;

      }

    } catch (_) {

      missing.add('job_preferences_menu');

      missingFields['job_preferences_menu'] = const [

        'resume',

        'experience_level_label',

        'expected_salary_label',

        'preferred_job_type',

        'preferred_location',

        'bio',

      ];

    }



    // Work experience only after experience_level is known as experienced.

    final levelKnown = UserStorage().experienceLevel.isNotEmpty ||

        (prefsModel?.experienceLevel != null &&

            prefsModel!.experienceLevel!.trim().isNotEmpty);

    if (levelKnown && !skipsWorkExperience) {

      try {

        workRes = await api.getWithAuth(ApiConfig.workExperiencesEndpoint);

        if (!_hasWorkExperience(workRes)) {

          missing.add('work_experience_menu');

          missingFields['work_experience_menu'] = const ['work_experience_menu'];

        }

      } catch (_) {

        missing.add('work_experience_menu');

        missingFields['work_experience_menu'] = const ['work_experience_menu'];

      }

    }



    final requiredSections = sectionsFor(

      skipsWorkExperience: skipsWorkExperience,

      levelKnown: levelKnown,

    );

    final relevantMissing =

        missing.where(requiredSections.contains).toList();

    final relevantFields = <String, List<String>>{};

    for (final key in relevantMissing) {

      final fields = missingFields[key];

      if (fields != null && fields.isNotEmpty) {

        relevantFields[key] = fields;

      }

    }

    final total = requiredSections.length;

    final completed = total - relevantMissing.length;



    return ProfileCompletionResult(

      isComplete: relevantMissing.isEmpty,

      missingSectionKeys: relevantMissing,

      missingFieldsBySection: relevantFields,

      completedCount: completed.clamp(0, total),

      totalSections: total,

    );

  }



  static List<String> _missingPersonalFields(UserStorage storage) {

    final missing = <String>[];

    if (storage.fullName.trim().isEmpty) missing.add('full_name');

    if (storage.dob.trim().isEmpty) missing.add('date_of_birth');

    if (storage.gender.trim().isEmpty) missing.add('gender');

    if (storage.address.trim().isEmpty) missing.add('address');

    if (storage.cityId <= 0) missing.add('city');

    if (storage.localityId <= 0 && storage.localityName.trim().isEmpty) {

      missing.add('locality');

    }

    if (storage.profilePhoto.trim().isEmpty) missing.add('profile_photo');

    return missing;

  }



  static List<String> _missingEducationFields(dynamic response) {

    final missing = <String>[];

    if (response is! Map || response['success'] != true) {

      return const [

        'highest_qualification',

        'course_name',

        'university_board',

        'passing_year',

      ];

    }

    final data = response['data'] as Map? ?? {};

    if ((data['highest_qualification']?.toString().trim() ?? '').isEmpty) {

      missing.add('highest_qualification');

    }

    if ((data['course_name']?.toString().trim() ?? '').isEmpty) {

      missing.add('course_name');

    }

    if ((data['university']?.toString().trim() ?? '').isEmpty) {

      missing.add('university_board');

    }

    if ((data['passing_year']?.toString().trim() ?? '').isEmpty) {

      missing.add('passing_year');

    }

    return missing;

  }



  static List<String> _missingJobPreferenceFields(JobPreferencesModel? model) {

    if (model == null) {

      return const [

        'resume',

        'experience_level_label',

        'expected_salary_label',

        'preferred_job_type',

        'preferred_location',

        'bio',

      ];

    }

    final missing = <String>[];

    if (model.resume == null || model.resume!.trim().isEmpty) {

      missing.add('resume');

    }

    if (model.experienceLevel == null ||

        model.experienceLevel!.trim().isEmpty) {

      missing.add('experience_level_label');

    }

    final fresher = model.isFresher ||

        model.experienceLevel == ExperienceLevelData.fresher;

    if (!fresher &&

        (model.experienceYears == null || model.experienceYears! < 1)) {

      missing.add('experience_years_label');

    }

    if (model.expectedSalary == null || model.expectedSalary! <= 0) {

      missing.add('expected_salary_label');

    }

    if (model.preferredJobType == null ||

        model.preferredJobType!.trim().isEmpty) {

      missing.add('preferred_job_type');

    }

    if (model.preferredLocation == null ||

        model.preferredLocation!.trim().isEmpty) {

      missing.add('preferred_location');

    }

    if (model.bio == null || model.bio!.trim().isEmpty) {

      missing.add('bio');

    }

    return missing;

  }



  static bool _hasWorkExperience(dynamic response) {

    if (response is! Map || response['success'] != true) return false;

    final data = response['data'] as Map? ?? {};

    final list = data['work_experiences'] as List? ?? [];

    return list.isNotEmpty;

  }



  static bool _hasSkills(dynamic response) {

    if (response is! Map || response['success'] != true) return false;

    final data = response['data'] as Map? ?? {};

    final ids = data['skill_ids'] as List? ?? [];

    if (ids.isNotEmpty) return true;

    final skills = data['skills'] as List? ?? [];

    return skills.isNotEmpty;

  }

}


