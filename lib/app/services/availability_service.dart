import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/user_storage.dart';
import 'location_sync.dart';

/// Loads and updates the seeker's availability (employers see contact details
/// only while available).
class AvailabilityService {
  AvailabilityService._();

  static final ApiService _api = ApiService();

  /// GET /profile/availability. Falls back to the stored value on any error.
  static Future<bool> fetch() async {
    if (!UserStorage().isLoggedIn) return UserStorage().isAvailable;
    try {
      final response = await _api
          .getWithAuth(ApiConfig.availabilityEndpoint)
          .timeout(const Duration(seconds: 20));
      if (response is Map && response['success'] == true) {
        final parsed = _parseFromPayload(response);
        if (parsed != null) {
          UserStorage().updateIsAvailable(parsed);
          return parsed;
        }
      }
    } catch (_) {}
    return UserStorage().isAvailable;
  }

  /// POST /profile/availability/update with `{ "is_available": bool }`.
  static Future<bool> update(bool value) async {
    final response = await _api.postWithAuth(
      ApiConfig.availabilityUpdateEndpoint,
      body: {'is_available': value},
    );

    if (response is! Map) {
      throw 'invalid_server_response';
    }

    if (response['success'] != true) {
      throw _extractErrorMessage(response);
    }

    final newValue = _parseFromPayload(response) ?? value;
    _persistUpdateResponse(response, newValue);
    return newValue;
  }

  static void _persistUpdateResponse(Map response, bool value) {
    final data = response['data'];
    if (data is Map && data['user'] is Map) {
      LocationSync.mergeAuthOrProfileResponse(
        Map<dynamic, dynamic>.from(data),
      );
    }
    UserStorage().updateIsAvailable(value);
  }

  static bool? _parseFromPayload(dynamic response) {
    if (response is! Map) return null;
    final root = Map<String, dynamic>.from(response);

    if (root.containsKey('is_available')) {
      return _readBool(root['is_available'], defaultValue: true);
    }

    final data = root['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      if (map.containsKey('is_available')) {
        return _readBool(map['is_available'], defaultValue: true);
      }
      final user = map['user'];
      if (user is Map && user.containsKey('is_available')) {
        return _readBool(user['is_available'], defaultValue: true);
      }
    }

    final user = root['user'];
    if (user is Map && user.containsKey('is_available')) {
      return _readBool(user['is_available'], defaultValue: true);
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
      final fieldErrors = errors['is_available'];
      if (fieldErrors is List && fieldErrors.isNotEmpty) {
        return fieldErrors.first.toString();
      }
    }

    return 'something_went_wrong';
  }
}
