import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../utils/helpers.dart';

class AppSettingsRepository {
  AppSettingsRepository._();
  static final instance = AppSettingsRepository._();

  Future<Map<String, dynamic>> getSettings() async {
    final response = await ApiClient.instance.get(
      ApiConstants.employerSettings,
      queryParams: {
        // bust caches so admin toggle is fresh
        '_ts': DateTime.now().millisecondsSinceEpoch,
      },
    );
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  /// Read registration approval flags from GET /employer/settings.
  Future<RegistrationSettingsFlags> getRegistrationFlags() async {
    try {
      final data = await getSettings();
      final reg = data['registration'];
      if (reg is! Map) {
        debugPrint('[RegistrationSettings] no registration block');
        return RegistrationSettingsFlags.unknown();
      }
      final map = Map<String, dynamic>.from(reg);

      final requireExplicit =
          Helpers.asBool(map['require_registration_approval']);
      final hasAutoKey = map.containsKey('auto_approve_on_register');
      final autoApprove = Helpers.asBool(map['auto_approve_on_register']);

      // If auto_approve is explicitly false, treat as approval required
      // (covers admin ON even if require_* flag lags).
      final requireApproval =
          requireExplicit || (hasAutoKey && !autoApprove);

      debugPrint(
        '[RegistrationSettings] require=$requireApproval '
        'auto=$autoApprove raw=$map',
      );

      return RegistrationSettingsFlags(
        requireApproval: requireApproval,
        autoApprove: autoApprove && !requireApproval,
        loaded: true,
      );
    } catch (e) {
      debugPrint('[RegistrationSettings] fetch failed: $e');
      // Do NOT default to auto-approve — rely on register response keys only.
      return RegistrationSettingsFlags.unknown();
    }
  }
}

class RegistrationSettingsFlags {
  final bool requireApproval;
  final bool autoApprove;
  final bool loaded;

  const RegistrationSettingsFlags({
    required this.requireApproval,
    required this.autoApprove,
    required this.loaded,
  });

  factory RegistrationSettingsFlags.unknown() => const RegistrationSettingsFlags(
        requireApproval: false,
        autoApprove: false,
        loaded: false,
      );
}
