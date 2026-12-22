import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

import '../utils/candidate_availability.dart';

/// Centralized local storage. All keys are private to prevent typos.
class AppPreferences {
  AppPreferences._();

  /// Isolated from the Job Seeker GetStorage box so `user_id` /
  /// `is_logged_in` cannot overwrite each other.
  static final _box = GetStorage('employer');

  // Keys
  static const _kToken = 'token';
  static const _kRefreshToken = 'refresh_token';
  static const _kUserId = 'user_id';
  static const _kUserData = 'user_data';
  static const _kCompanyData = 'company_data';
  static const _kThemeMode = 'theme_mode';
  static const _kLocaleCode = 'locale_code';
  static const _kLocaleCountry = 'locale_country';
  static const _kIsLoggedIn = 'is_logged_in';
  static const _kIsOnboarded = 'is_onboarded';
  static const _kIsProfileComplete = 'is_profile_complete';
  static const _kIsCompanyVerified = 'is_company_verified';
  static const _kFcmToken = 'fcm_token';
  /// Survives logout: city/tehsil chosen during register when API omits them.
  static const _kPendingLocation = 'pending_register_location';
  /// Local hired staff cache — API list often omits employer hire status.
  static const _kHiredStaffCache = 'hired_staff_cache';

  // ── Token ──────────────────────────────────────────────
  static void saveToken(String token) => _box.write(_kToken, token);
  static String? getToken() => _box.read<String>(_kToken);
  static void removeToken() => _box.remove(_kToken);

  static void saveRefreshToken(String token) => _box.write(_kRefreshToken, token);
  static String? getRefreshToken() => _box.read<String>(_kRefreshToken);

  // ── User ───────────────────────────────────────────────
  static void saveUserId(String id) => _box.write(_kUserId, id);
  static String? getUserId() => _box.read<String>(_kUserId);

  static void saveUserData(Map<String, dynamic> data) =>
      _box.write(_kUserData, data);
  static Map<String, dynamic>? getUserData() {
    final raw = _box.read(_kUserData);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }
  static void removeUserData() => _box.remove(_kUserData);

  /// Saves city/tehsil from register so login can restore when API returns null.
  static void savePendingRegisterLocation(Map<String, dynamic> data) =>
      _box.write(_kPendingLocation, data);

  static Map<String, dynamic>? getPendingRegisterLocation() {
    final raw = _box.read(_kPendingLocation);
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  static void clearPendingRegisterLocation() => _box.remove(_kPendingLocation);

  static void saveCompanyData(Map<String, dynamic> data) =>
      _box.write(_kCompanyData, data);
  static Map<String, dynamic>? getCompanyData() =>
      _box.read<Map<String, dynamic>>(_kCompanyData);

  // ── Auth flags ─────────────────────────────────────────
  static void setLoggedIn(bool value) => _box.write(_kIsLoggedIn, value);
  static bool isLoggedIn() => _box.read<bool>(_kIsLoggedIn) ?? false;

  static void setOnboarded(bool value) => _box.write(_kIsOnboarded, value);
  static bool isOnboarded() => _box.read<bool>(_kIsOnboarded) ?? false;

  static void setProfileComplete(bool value) =>
      _box.write(_kIsProfileComplete, value);
  static bool isProfileComplete() =>
      _box.read<bool>(_kIsProfileComplete) ?? false;

  static void setCompanyVerified(bool value) =>
      _box.write(_kIsCompanyVerified, value);
  static bool isCompanyVerified() =>
      _box.read<bool>(_kIsCompanyVerified) ?? false;

  // ── Theme ──────────────────────────────────────────────
  static void saveThemeMode(ThemeMode mode) =>
      _box.write(_kThemeMode, mode.index);

  static ThemeMode getThemeMode() {
    // App is light-mode only.
    return ThemeMode.light;
  }

  // ── Locale ─────────────────────────────────────────────
  static void saveLocale(String langCode, String countryCode) {
    _box.write(_kLocaleCode, langCode);
    _box.write(_kLocaleCountry, countryCode);
  }

  static Locale getLocale() {
    final code = _box.read<String>(_kLocaleCode) ?? 'hi';
    final country = _box.read<String>(_kLocaleCountry) ?? 'IN';
    return Locale(code, country);
  }

  // ── FCM ────────────────────────────────────────────────
  static void saveFcmToken(String token) => _box.write(_kFcmToken, token);
  static String? getFcmToken() => _box.read<String>(_kFcmToken);

  // ── Hired staff cache ──────────────────────────────────
  static void saveHiredStaffItem(Map<String, dynamic> item) {
    final id = item['id']?.toString().trim() ?? '';
    if (id.isEmpty) return;
    final cache = Map<String, dynamic>.from(getHiredStaffCache());
    cache[id] = _withoutContact({
      ...item,
      'id': id,
      'status': 'hired',
      'status_label': item['status_label'] ?? 'Hired',
      'hired_at': item['hired_at'] ?? DateTime.now().toIso8601String(),
    });
    _box.write(_kHiredStaffCache, cache);
  }

  /// Seeker phone/resume are never kept on device; they can be hidden anytime.
  static Map<String, dynamic> getHiredStaffCache() {
    final raw = _box.read(_kHiredStaffCache);
    if (raw is! Map) return {};
    return raw.map<String, dynamic>(
      (key, value) => MapEntry(
        key.toString(),
        value is Map ? _withoutContact(value) : value,
      ),
    );
  }

  static Map<String, dynamic> _withoutContact(Map item) {
    final out = Map<String, dynamic>.from(item);
    for (final key in CandidateAvailability.contactKeys) {
      out.remove(key);
    }
    for (final entry in out.entries.toList()) {
      final value = entry.value;
      if (value is Map) {
        final nested = Map<String, dynamic>.from(value);
        for (final key in CandidateAvailability.contactKeys) {
          nested.remove(key);
        }
        out[entry.key] = nested;
      }
    }
    return out;
  }

  static Set<String> getHiredStaffIds() =>
      getHiredStaffCache().keys.map((e) => e.toString()).toSet();

  static void removeHiredStaffItem(String id) {
    final cache = Map<String, dynamic>.from(getHiredStaffCache());
    cache.remove(id);
    _box.write(_kHiredStaffCache, cache);
  }

  static void clearHiredStaffCache() => _box.remove(_kHiredStaffCache);

  // Activity history is kept per employer so dismissed cards stay seen.
  static Map<String, dynamic>? getHomeJobActivity(String employerId) {
    final raw = _box.read('home_job_activity/$employerId');
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  static void saveHomeJobActivity(
    String employerId,
    Map<String, dynamic> activity,
  ) => _box.write('home_job_activity/$employerId', activity);

  // ── Logout / Clear ─────────────────────────────────────
  static void clearAll() {
    _box.remove(_kToken);
    _box.remove(_kRefreshToken);
    _box.remove(_kUserId);
    _box.remove(_kUserData);
    _box.remove(_kCompanyData);
    _box.remove(_kIsLoggedIn);
    _box.remove(_kIsProfileComplete);
    _box.remove(_kIsCompanyVerified);
    _box.remove(_kFcmToken);
    _box.remove(_kHiredStaffCache);
    // Keep theme & locale preferences
  }
}
