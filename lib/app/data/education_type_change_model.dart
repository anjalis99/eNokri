import 'package:get/get.dart';

import '../controllers/localization_controller.dart';

class EducationTypeChangePrompt {
  final String title;
  final String message;
  final String messageHi;
  final String actionLabel;
  final String confirm;
  final String confirmHi;

  const EducationTypeChangePrompt({
    required this.title,
    required this.message,
    required this.messageHi,
    required this.actionLabel,
    required this.confirm,
    required this.confirmHi,
  });

  factory EducationTypeChangePrompt.fromJson(Map json) {
    return EducationTypeChangePrompt(
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      messageHi: json['message_hi']?.toString() ?? '',
      actionLabel: json['action_label']?.toString() ?? '',
      confirm: json['confirm']?.toString() ?? '',
      confirmHi: json['confirm_hi']?.toString() ?? '',
    );
  }

  bool get _preferHindi {
    try {
      return Get.find<LocalizationController>().isHindi;
    } catch (_) {
      return Get.locale?.languageCode == 'hi';
    }
  }

  String get localizedMessage {
    if (_preferHindi && messageHi.trim().isNotEmpty) return messageHi.trim();
    return message.trim();
  }

  String get localizedConfirm {
    if (_preferHindi && confirmHi.trim().isNotEmpty) return confirmHi.trim();
    return confirm.trim();
  }
}

class EducationTypeChange {
  final String current;
  final bool profileComplete;
  final bool canSwitchToEducated;
  final bool canSwitchToUneducated;
  final bool showSwitchOption;
  final List<String> allowedTargets;
  final EducationTypeChangePrompt? prompt;

  const EducationTypeChange({
    required this.current,
    required this.profileComplete,
    required this.canSwitchToEducated,
    required this.canSwitchToUneducated,
    required this.showSwitchOption,
    required this.allowedTargets,
    this.prompt,
  });

  factory EducationTypeChange.fromJson(Map json) {
    final targets = <String>[];
    final rawTargets = json['allowed_targets'];
    if (rawTargets is List) {
      for (final t in rawTargets) {
        final value = t?.toString().trim().toLowerCase() ?? '';
        if (value.isNotEmpty) targets.add(value);
      }
    }

    final promptRaw = json['prompt'];
    return EducationTypeChange(
      current: json['current']?.toString().trim().toLowerCase() ?? '',
      profileComplete: json['profile_complete'] == true,
      canSwitchToEducated: json['can_switch_to_educated'] == true,
      canSwitchToUneducated: json['can_switch_to_uneducated'] == true,
      showSwitchOption: json['show_switch_option'] == true,
      allowedTargets: targets,
      prompt: promptRaw is Map
          ? EducationTypeChangePrompt.fromJson(Map<String, dynamic>.from(promptRaw))
          : null,
    );
  }

  /// Parses from profile / education API `data` map (or nested under `user`).
  static EducationTypeChange? fromResponseData(dynamic data) {
    if (data is! Map) return null;
    final root = data['education_type_change'];
    if (root is Map) {
      return EducationTypeChange.fromJson(Map<String, dynamic>.from(root));
    }
    final user = data['user'];
    if (user is Map) {
      final nested = user['education_type_change'];
      if (nested is Map) {
        return EducationTypeChange.fromJson(Map<String, dynamic>.from(nested));
      }
    }
    return null;
  }

  bool canSwitchTo(String target) {
    final t = target.trim().toLowerCase();
    if (t.isEmpty || t == current) return false;
    if (!allowedTargets.contains(t)) return false;
    if (t == 'educated') return canSwitchToEducated;
    if (t == 'uneducated') return canSwitchToUneducated;
    return false;
  }

  /// Types to show in UI: current + switchable targets.
  /// Complete educated users never see Uneducated.
  List<String> get visibleTypes {
    final set = <String>{};
    if (current.isNotEmpty) set.add(current);
    for (final t in allowedTargets) {
      if (canSwitchTo(t)) set.add(t);
    }
    // Fallback when API omitted flags but current exists
    if (set.isEmpty && current.isNotEmpty) set.add(current);
    return ['educated', 'uneducated'].where(set.contains).toList();
  }

  String? get primarySwitchTarget {
    for (final t in allowedTargets) {
      if (canSwitchTo(t)) return t;
    }
    return null;
  }

  /// App-localized copy for switch banner / dialog (not raw API English).
  static String localizedSwitchTitle(String targetType) {
    final t = targetType.trim().toLowerCase();
    if (t == 'educated') return 'upgrade_to_educated_title'.tr;
    if (t == 'uneducated') return 'upgrade_to_uneducated_title'.tr;
    return 'switch_user_type_title'.tr;
  }

  static String localizedSwitchMessage(String targetType) {
    final t = targetType.trim().toLowerCase();
    if (t == 'educated') return 'upgrade_to_educated_message'.tr;
    if (t == 'uneducated') return 'upgrade_to_uneducated_message'.tr;
    return 'switch_user_type_confirm'.tr.replaceAll('@type', t.tr);
  }

  static String localizedSwitchConfirm(String targetType) {
    final t = targetType.trim().toLowerCase();
    if (t == 'educated') return 'upgrade_to_educated_confirm'.tr;
    if (t == 'uneducated') return 'upgrade_to_uneducated_confirm'.tr;
    return 'switch_user_type_confirm'.tr.replaceAll('@type', t.tr);
  }

  static String localizedSwitchAction(String targetType) {
    final t = targetType.trim().toLowerCase();
    if (t == 'educated') return 'switch_to_educated'.tr;
    if (t == 'uneducated') return 'switch_to_uneducated'.tr;
    return 'switch_action'.tr;
  }
}
