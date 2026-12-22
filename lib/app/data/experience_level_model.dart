import 'package:get/get.dart';

import '../controllers/localization_controller.dart';

class ExperienceLevelOption {
  final String value;
  final String label;
  final String labelHi;
  final String description;
  final String descriptionHi;

  const ExperienceLevelOption({
    required this.value,
    this.label = '',
    this.labelHi = '',
    this.description = '',
    this.descriptionHi = '',
  });

  factory ExperienceLevelOption.fromJson(Map json) {
    return ExperienceLevelOption(
      value: json['value']?.toString().trim().toLowerCase() ?? '',
      label: json['label']?.toString() ?? '',
      labelHi: json['label_hi']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      descriptionHi: json['description_hi']?.toString() ?? '',
    );
  }

  bool get _preferHindi {
    try {
      return Get.find<LocalizationController>().isHindi;
    } catch (_) {
      return Get.locale?.languageCode == 'hi';
    }
  }

  /// App JSON (en/hi) first so language switch is consistent everywhere.
  String get localizedLabel {
    if (value == ExperienceLevelData.fresher) {
      return 'experience_level_fresher'.tr;
    }
    if (value == ExperienceLevelData.experienced) {
      return 'experience_level_experienced'.tr;
    }
    if (_preferHindi && labelHi.trim().isNotEmpty) return labelHi.trim();
    if (label.trim().isNotEmpty) return label.trim();
    return value;
  }

  String get localizedDescription {
    if (value == ExperienceLevelData.fresher) {
      return 'experience_level_fresher_desc'.tr;
    }
    if (value == ExperienceLevelData.experienced) {
      return 'experience_level_experienced_desc'.tr;
    }
    if (_preferHindi && descriptionHi.trim().isNotEmpty) {
      return descriptionHi.trim();
    }
    return description.trim();
  }
}

class ExperienceLevelPrompt {
  final String title;
  final String titleHi;
  final String fresherConfirm;
  final String fresherConfirmHi;

  const ExperienceLevelPrompt({
    this.title = '',
    this.titleHi = '',
    this.fresherConfirm = '',
    this.fresherConfirmHi = '',
  });

  factory ExperienceLevelPrompt.fromJson(Map json) {
    return ExperienceLevelPrompt(
      title: json['title']?.toString() ?? '',
      titleHi: json['title_hi']?.toString() ?? '',
      fresherConfirm: json['fresher_confirm']?.toString() ?? '',
      fresherConfirmHi: json['fresher_confirm_hi']?.toString() ?? '',
    );
  }

  bool get _preferHindi {
    try {
      return Get.find<LocalizationController>().isHindi;
    } catch (_) {
      return Get.locale?.languageCode == 'hi';
    }
  }

  /// Prefer app JSON so EN/HI switch stays correct.
  String get localizedTitle {
    final fromJson = 'experience_level_title'.tr.trim();
    if (fromJson.isNotEmpty && fromJson != 'experience_level_title') {
      return fromJson;
    }
    if (_preferHindi && titleHi.trim().isNotEmpty) return titleHi.trim();
    return title.trim();
  }

  String get localizedFresherConfirm {
    final fromJson = 'experience_level_fresher_confirm'.tr.trim();
    if (fromJson.isNotEmpty && fromJson != 'experience_level_fresher_confirm') {
      return fromJson;
    }
    if (_preferHindi && fresherConfirmHi.trim().isNotEmpty) {
      return fresherConfirmHi.trim();
    }
    return fresherConfirm.trim();
  }
}

class ExperienceLevelData {
  static const String fresher = 'fresher';
  static const String experienced = 'experienced';

  final String? experienceLevel;
  final List<ExperienceLevelOption> options;
  final ExperienceLevelPrompt? prompt;
  final bool requiresWorkExperience;
  final bool skipsWorkExperience;

  const ExperienceLevelData({
    this.experienceLevel,
    this.options = const [],
    this.prompt,
    this.requiresWorkExperience = false,
    this.skipsWorkExperience = false,
  });

  bool get isFresher => experienceLevel == fresher;
  bool get isExperienced => experienceLevel == experienced;

  factory ExperienceLevelData.fromJson(Map<String, dynamic> json) {
    final level = json['experience_level']?.toString().trim().toLowerCase();
    final options = <ExperienceLevelOption>[];
    final rawOptions = json['experience_level_options'];
    if (rawOptions is List) {
      for (final item in rawOptions) {
        if (item is Map) {
          final opt = ExperienceLevelOption.fromJson(item);
          if (opt.value.isNotEmpty) options.add(opt);
        }
      }
    }

    final promptRaw = json['experience_level_prompt'];
    final requires = json['requires_work_experience'] == true ||
        (json['requires_work_experience'] == null && level == experienced);
    final skips = json['skips_work_experience'] == true ||
        (json['skips_work_experience'] == null && level == fresher);

    return ExperienceLevelData(
      experienceLevel: (level != null && level.isNotEmpty) ? level : null,
      options: options.isNotEmpty ? options : defaultOptions,
      prompt: promptRaw is Map
          ? ExperienceLevelPrompt.fromJson(Map<String, dynamic>.from(promptRaw))
          : defaultPrompt,
      requiresWorkExperience: requires,
      skipsWorkExperience: skips,
    );
  }

  /// Parses from profile / job-preferences / education API `data` maps.
  static ExperienceLevelData? fromResponseData(dynamic data) {
    if (data is! Map) return null;
    final map = Map<String, dynamic>.from(data);
    if (map.containsKey('experience_level') ||
        map.containsKey('experience_level_options') ||
        map.containsKey('skips_work_experience') ||
        map.containsKey('requires_work_experience')) {
      return ExperienceLevelData.fromJson(map);
    }
    final user = map['user'];
    if (user is Map) {
      return ExperienceLevelData.fromJson(Map<String, dynamic>.from(user));
    }
    return null;
  }

  /// Labels/descriptions come from en.json / hi.json via `.tr` — not hardcoded.
  static const List<ExperienceLevelOption> defaultOptions = [
    ExperienceLevelOption(value: fresher),
    ExperienceLevelOption(value: experienced),
  ];

  static const ExperienceLevelPrompt defaultPrompt = ExperienceLevelPrompt();
}
