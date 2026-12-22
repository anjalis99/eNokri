import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/user_storage.dart';
import 'location_sync.dart';

/// Loads and updates the NEW_JOB_POSTED alert preference (not account status).
class NewJobNotificationService {
  NewJobNotificationService._();

  static final ApiService _api = ApiService();

  /// Reads `new_job_notifications_enabled` from GET /home (Option A).
  static bool? parseEnabledFromHomeResponse(dynamic response) {
    return _parseEnabledFromPayload(response);
  }

  /// Reads from login/profile user object (Option C).
  static bool? parseEnabledFromUser(Map<String, dynamic> user) {
    if (!user.containsKey('new_job_notifications_enabled')) return null;
    return _readBool(user['new_job_notifications_enabled'], defaultValue: true);
  }

  /// Loads setting via GET /home (recommended on home screen load).
  static Future<bool?> getFromHome() async {
    if (!UserStorage().isLoggedIn) return null;
    try {
      final response =
          await _api.getHome().timeout(const Duration(seconds: 20));
      return parseEnabledFromHomeResponse(response);
    } catch (_) {
      return null;
    }
  }

  /// Dedicated GET /profile/new-job-notifications (Option B).
  static Future<bool> getNewJobNotificationSetting() async {
    final response =
        await _api.getWithAuth(ApiConfig.newJobNotificationsEndpoint);

    if (response is Map && response['success'] == true) {
      final enabled = _parseEnabledFromPayload(response);
      if (enabled != null) return enabled;
    }

    final fromHome = await getFromHome();
    if (fromHome != null) return fromHome;

    return UserStorage().newJobNotificationsEnabled;
  }

  /// POST /profile/new-job-notifications/update with `{ "enabled": bool }`.
  static Future<bool> updateNewJobNotificationSetting(bool enabled) async {
    final response = await _api.postWithAuth(
      ApiConfig.newJobNotificationsUpdateEndpoint,
      body: {'enabled': enabled},
    );

    if (response is! Map) {
      throw 'invalid_server_response';
    }

    if (response['success'] != true) {
      throw _extractErrorMessage(response);
    }

    final parsed = _parseEnabledFromPayload(response);
    final newValue = parsed ?? enabled;
    _persistUpdateResponse(response, newValue);
    return newValue;
  }

  static void _persistUpdateResponse(Map response, bool enabled) {
    final data = response['data'];
    if (data is Map) {
      LocationSync.mergeAuthOrProfileResponse(
        Map<dynamic, dynamic>.from(data),
      );
      return;
    }

    final user = response['user'];
    if (user is Map) {
      UserStorage().saveUser({'user': user});
      return;
    }

    UserStorage().updateNewJobNotificationsEnabled(enabled);
  }

  static bool? _parseEnabledFromPayload(dynamic response) {
    if (response is! Map) return null;
    final root = Map<String, dynamic>.from(response);

    if (root.containsKey('new_job_notifications_enabled')) {
      return _readBool(
        root['new_job_notifications_enabled'],
        defaultValue: true,
      );
    }

    final data = root['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      if (map.containsKey('new_job_notifications_enabled')) {
        return _readBool(
          map['new_job_notifications_enabled'],
          defaultValue: true,
        );
      }
      final user = map['user'];
      if (user is Map) {
        return parseEnabledFromUser(Map<String, dynamic>.from(user));
      }
    }

    final user = root['user'];
    if (user is Map) {
      return parseEnabledFromUser(Map<String, dynamic>.from(user));
    }

    return null;
  }

  static bool _readBool(dynamic value, {required bool defaultValue}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    final text = value.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return defaultValue;
  }

  static String _extractErrorMessage(Map response) {
    final message = response['message']?.toString().trim();
    if (message != null && message.isNotEmpty) return message;

    final errors = response['errors'];
    if (errors is Map) {
      final enabledErrors = errors['enabled'];
      if (enabledErrors is List && enabledErrors.isNotEmpty) {
        return enabledErrors.first.toString();
      }
    }

    return 'something_went_wrong';
  }
}
