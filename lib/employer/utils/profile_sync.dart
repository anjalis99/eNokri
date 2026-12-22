import 'package:get/get.dart';

import '../modules/dashboard/dashboard_controller.dart';
import '../modules/profile/profile_controller.dart';
import '../repositories/profile_repository.dart';
import '../storage/app_preferences.dart';
import '../widgets/city_locality_picker.dart';

/// Keeps employer profile data in sync across dashboard, profile, and prefs.
class ProfileSync {
  ProfileSync._();

  static bool _hasLocationObject(dynamic value) {
    if (value is! Map) return false;
    final map = Map<String, dynamic>.from(value);
    final id = map['id'] ??
        map['city_id'] ??
        map['locality_id'] ??
        map['tehsil_id'] ??
        map['village_id'];
    final name = (map['name'] ?? map['label'] ?? map['title'] ?? '')
        .toString()
        .trim();
    return id != null || name.isNotEmpty;
  }

  static bool _hasScalar(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    return true;
  }

  /// Flatten tehsil/village aliases into locality_* so edit-profile autofill
  /// always finds a single canonical shape.
  static Map<String, dynamic> normalizeLocationFields(
    Map<String, dynamic> raw,
  ) {
    final out = Map<String, dynamic>.from(raw);

    // Nested employer payload.
    if (out['employer'] is Map) {
      final employer = Map<String, dynamic>.from(out['employer'] as Map);
      final normalizedEmployer = normalizeLocationFields(employer);
      out['employer'] = normalizedEmployer;
      // Promote only non-empty location fields (never promote null).
      for (final key in [
        'city_id',
        'city',
        'locality_id',
        'locality',
        'locality_type',
        'tehsil_id',
        'tehsil',
        'village_id',
        'village',
      ]) {
        final v = normalizedEmployer[key];
        if (!_hasScalar(out[key]) &&
            !_hasLocationObject(out[key]) &&
            (_hasScalar(v) || _hasLocationObject(v))) {
          out[key] = v;
        }
      }
    }

    // Drop useless null / empty location keys so they cannot wipe cache on merge.
    for (final key in [
      'city_id',
      'city',
      'locality_id',
      'locality',
      'locality_type',
      'tehsil_id',
      'tehsil',
      'village_id',
      'village',
    ]) {
      final v = out[key];
      if (!_hasScalar(v) && !_hasLocationObject(v)) {
        out.remove(key);
      }
    }

    final cityId = _locationIdOf(out['city_id']) ?? _locationIdOf(out['city']);
    if (cityId != null) out['city_id'] = cityId;

    final localityId = _locationIdOf(out['locality_id']) ??
        _locationIdOf(out['tehsil_id']) ??
        _locationIdOf(out['village_id']) ??
        _locationIdOf(out['locality']) ??
        _locationIdOf(out['tehsil']) ??
        _locationIdOf(out['village']);
    if (localityId != null) {
      out['locality_id'] = localityId;
      out['tehsil_id'] = out['tehsil_id'] ?? localityId;
    }

    if (!_hasLocationObject(out['locality'])) {
      if (_hasLocationObject(out['tehsil'])) {
        out['locality'] = out['tehsil'];
      } else if (_hasLocationObject(out['village'])) {
        out['locality'] = out['village'];
      }
    }
    if (_hasLocationObject(out['locality']) &&
        !_hasLocationObject(out['tehsil'])) {
      out['tehsil'] = out['locality'];
    }

    final type = (out['locality_type'] ??
            (out['locality'] is Map
                ? (out['locality'] as Map)['type']
                : null) ??
            (out['tehsil'] is Map ? (out['tehsil'] as Map)['type'] : null))
        ?.toString()
        .trim();
    if (type != null && type.isNotEmpty) {
      out['locality_type'] = type;
    }

    return out;
  }

  /// Merges API/incoming employer data into existing prefs without wiping
  /// city / locality objects or filled personal fields when incoming is empty.
  static Map<String, dynamic> mergeUserData(
    Map<String, dynamic>? existing,
    Map<String, dynamic> incoming,
  ) {
    final base = normalizeLocationFields(
      Map<String, dynamic>.from(existing ?? {}),
    );
    final incomingNorm = normalizeLocationFields(
      Map<String, dynamic>.from(incoming),
    );
    final merged = <String, dynamic>{...base, ...incomingNorm};

    final incomingCityId = _locationIdOf(
      incomingNorm['city_id'] ?? incomingNorm['city'],
    );
    final baseCityId = _locationIdOf(base['city_id'] ?? base['city']);
    if (!_hasLocationObject(incomingNorm['city']) &&
        _hasLocationObject(base['city']) &&
        (incomingCityId == null ||
            baseCityId == null ||
            incomingCityId == baseCityId)) {
      merged['city'] = base['city'];
    }

    final incomingLocalityId = _locationIdOf(
      incomingNorm['locality_id'] ??
          incomingNorm['tehsil_id'] ??
          incomingNorm['locality'] ??
          incomingNorm['tehsil'],
    );
    final baseLocalityId = _locationIdOf(
      base['locality_id'] ??
          base['tehsil_id'] ??
          base['locality'] ??
          base['tehsil'],
    );
    if (!_hasLocationObject(incomingNorm['locality']) &&
        !_hasLocationObject(incomingNorm['tehsil']) &&
        _hasLocationObject(base['locality']) &&
        (incomingLocalityId == null ||
            baseLocalityId == null ||
            incomingLocalityId == baseLocalityId)) {
      merged['locality'] = base['locality'];
      if (_hasLocationObject(base['tehsil'])) {
        merged['tehsil'] = base['tehsil'];
      } else {
        merged['tehsil'] = base['locality'];
      }
    }

    for (final key in [
      'name',
      'full_name',
      'display_name',
      'email',
      'address',
      'mobile',
      'mobile_display',
      'profile_photo',
      'company_logo',
      'city_id',
      'locality_id',
      'tehsil_id',
      'locality_type',
    ]) {
      if (!_hasScalar(incomingNorm[key]) && _hasScalar(base[key])) {
        merged[key] = base[key];
      }
    }

    // Normalise ids from nested maps when only objects exist.
    if (!_hasScalar(merged['city_id']) && merged['city'] is Map) {
      merged['city_id'] =
          (merged['city'] as Map)['id'] ?? (merged['city'] as Map)['city_id'];
    }
    if (!_hasScalar(merged['locality_id'])) {
      final loc = merged['locality'] is Map
          ? merged['locality'] as Map
          : (merged['tehsil'] is Map ? merged['tehsil'] as Map : null);
      if (loc != null) {
        merged['locality_id'] =
            loc['id'] ?? loc['locality_id'] ?? loc['tehsil_id'];
      }
      merged['locality_id'] =
          merged['locality_id'] ?? merged['tehsil_id'] ?? merged['village_id'];
    }
    if (_hasScalar(merged['locality_id']) && !_hasScalar(merged['tehsil_id'])) {
      merged['tehsil_id'] = merged['locality_id'];
    }

    final display = (merged['display_name'] ??
            merged['name'] ??
            merged['full_name'] ??
            '')
        .toString()
        .trim();
    if (display.isNotEmpty) {
      merged['name'] = merged['name'] ?? display;
      merged['full_name'] = merged['full_name'] ?? display;
      merged['display_name'] = display;
    }

    return normalizeLocationFields(merged);
  }

  /// Merges city/tehsil saved during register when login/dashboard returns null.
  static Map<String, dynamic> mergePendingRegisterLocation(
    Map<String, dynamic> employer, {
    required String mobile,
  }) {
    final pending = AppPreferences.getPendingRegisterLocation();
    final normalized = normalizeLocationFields(employer);
    if (pending == null) return normalized;

    final pendingMobile = (pending['mobile'] ?? '').toString().trim();
    final loginMobile = mobile.trim();
    if (pendingMobile.isNotEmpty &&
        loginMobile.isNotEmpty &&
        pendingMobile.replaceAll(RegExp(r'\D'), '') !=
            loginMobile.replaceAll(RegExp(r'\D'), '')) {
      return normalized;
    }

    // Pending fills gaps (tehsil) that login/dashboard often return as null.
    return mergeUserData(normalized, pending);
  }

  /// Pushes stashed register tehsil to server via personal/update (works; register often drops it).
  static Future<void> syncPendingLocationToServer({
    required ProfileRepository profileRepo,
    required String mobile,
  }) async {
    final pending = AppPreferences.getPendingRegisterLocation();
    if (pending == null) return;

    final pendingMobile = (pending['mobile'] ?? '').toString().trim();
    final loginMobile = mobile.trim();
    if (pendingMobile.isNotEmpty &&
        loginMobile.isNotEmpty &&
        pendingMobile.replaceAll(RegExp(r'\D'), '') !=
            loginMobile.replaceAll(RegExp(r'\D'), '')) {
      return;
    }

    final cityId = parseLocationId(pending['city_id'] ?? pending['city']);
    final localityId = parseLocationId(pending['locality_id']) ??
        parseLocationId(pending['tehsil_id']) ??
        parseLocationId(pending['locality']);
    if (cityId == null || localityId == null) return;

    final current = AppPreferences.getUserData() ?? {};
    final name = (current['name'] ??
            current['full_name'] ??
            current['display_name'] ??
            pending['name'] ??
            '')
        .toString()
        .trim();
    final email = (current['email'] ?? pending['email'] ?? '').toString().trim();
    final address =
        (current['address'] ?? pending['address'] ?? '').toString().trim();
    final mob = (current['mobile'] ?? mobile).toString().trim();
    if (name.isEmpty || email.isEmpty) return;

    try {
      await profileRepo.updatePersonalInfo(
        name: name,
        email: email,
        mobile: mob,
        address: address.isEmpty ? null : address,
        cityId: cityId,
        localityId: localityId,
        localityType:
            (pending['locality_type'] ?? 'tehsil').toString().trim(),
      );

      final city = pending['city'] is Map
          ? Map<String, dynamic>.from(pending['city'] as Map)
          : null;
      final locality = pending['locality'] is Map
          ? Map<String, dynamic>.from(pending['locality'] as Map)
          : null;
      final merged = mergeUserData(current, {
        'city_id': cityId,
        'locality_id': localityId,
        'tehsil_id': localityId,
        'locality_type': pending['locality_type'] ?? 'tehsil',
        if (city != null) 'city': city,
        if (locality != null) ...{
          'locality': locality,
          'tehsil': locality,
        },
      });
      AppPreferences.saveUserData(merged);
      AppPreferences.clearPendingRegisterLocation();
    } catch (_) {
      // Keep pending for a later retry.
    }
  }

  static int? _locationIdOf(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is Map) {
      return _locationIdOf(
        value['id'] ??
            value['city_id'] ??
            value['locality_id'] ??
            value['tehsil_id'] ??
            value['village_id'],
      );
    }
    return int.tryParse(value.toString().trim());
  }

  static void applyPersonalUpdate({
    required String name,
    String? email,
    String? profilePhoto,
    String? address,
    int? cityId,
    int? localityId,
    Map<String, dynamic>? city,
    Map<String, dynamic>? locality,
  }) {
    final current = Map<String, dynamic>.from(
      AppPreferences.getUserData() ?? {},
    );
    current['name'] = name;
    current['full_name'] = name;
    current['display_name'] = name;
    if (email != null) current['email'] = email;
    if (address != null) current['address'] = address;
    if (cityId != null) current['city_id'] = cityId;
    if (localityId != null) {
      current['locality_id'] = localityId;
      current['tehsil_id'] = localityId;
    }
    if (city != null) current['city'] = city;
    if (locality != null) {
      current['locality'] = locality;
      current['tehsil'] = locality;
    }
    if (profilePhoto != null && profilePhoto.isNotEmpty) {
      current['profile_photo'] = profilePhoto;
      current['company_logo'] = profilePhoto;
    }
    AppPreferences.saveUserData(normalizeLocationFields(current));

    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().applyPersonalUpdate(
        name: name,
        profilePhoto: profilePhoto,
        address: address,
        cityId: cityId,
        localityId: localityId,
        city: city,
        locality: locality,
      );
    }
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().applyPersonalUpdate(
        name: name,
        email: email,
        profilePhoto: profilePhoto,
        address: address,
      );
    }
  }

  static void applyCompanyUpdate({
    String? companyName,
    String? logoUrl,
  }) {
    final current = Map<String, dynamic>.from(
      AppPreferences.getUserData() ?? {},
    );
    if (companyName != null && companyName.isNotEmpty) {
      current['company_name'] = companyName;
    }
    if (logoUrl != null && logoUrl.isNotEmpty) {
      current['company_logo'] = logoUrl;
      current['profile_photo'] = logoUrl;
    }
    AppPreferences.saveUserData(current);

    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().applyCompanyUpdate(
        companyName: companyName,
        logoUrl: logoUrl,
      );
    }
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().applyCompanyUpdate(
        companyName: companyName,
        logoUrl: logoUrl,
      );
    }
  }

  static Future<void> refreshEverywhere({bool showLoading = false}) async {
    final futures = <Future<void>>[];
    if (Get.isRegistered<DashboardController>()) {
      futures.add(
        Get.find<DashboardController>().loadDashboard(showLoading: showLoading),
      );
    }
    if (Get.isRegistered<ProfileController>()) {
      futures.add(
        Get.find<ProfileController>().loadProfile(showLoading: showLoading),
      );
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }
}
