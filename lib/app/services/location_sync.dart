import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/location_models.dart';
import '../data/user_storage.dart';

/// Keeps city + tehsil in sync across signup, login, and profile edit.
class LocationSync {
  LocationSync._();

  /// Save chosen city/tehsil locally and stash for login when API omits them.
  static void persistSelection({
    required CityItem city,
    required LocalityItem locality,
    String? mobile,
  }) {
    final storage = UserStorage();
    storage.setLocation(
      cityId: city.id,
      cityName: city.name,
      localityId: locality.id,
      localityName: locality.label,
      localityType: locality.apiType,
    );
    storage.savePendingLocation(
      mobile: mobile ?? storage.mobile,
      cityId: city.id,
      cityName: city.name,
      localityId: locality.id,
      localityName: locality.label,
      localityType: locality.apiType,
    );
  }

  /// Merge API auth/profile payload without wiping saved city/tehsil.
  static void mergeAuthOrProfileResponse(Map<dynamic, dynamic> data) {
    final storage = UserStorage();
    final prevCityId = storage.cityId;
    final prevCityName = storage.cityName;
    final prevLocalityId = storage.localityId;
    final prevLocalityName = storage.localityName;
    final prevLocalityType = storage.localityType;

    storage.saveUser(data);
    storage.patchLocationIfMissing(
      cityId: prevCityId,
      cityName: prevCityName,
      localityId: prevLocalityId,
      localityName: prevLocalityName,
      localityType: prevLocalityType,
    );
    storage.applyPendingLocationIfMissing(mobile: storage.mobile);

    final apiTehsilId = storage.extractLocalityIdFromPayload(data);
    if (apiTehsilId != null && apiTehsilId > 0) {
      storage.clearPendingLocation();
    }
  }

  /// Push city/tehsil to profile/update (register/login often drop tehsil).
  static Future<bool> syncToServer(
    ApiService api, {
    required String fullName,
    required String gender,
    required String dob,
    required String address,
    required CityItem city,
    required LocalityItem locality,
    String? filePath,
  }) async {
    if (city.id <= 0 || locality.id <= 0) return false;
    if (fullName.trim().isEmpty) return false;

    try {
      final response = await api.postMultipartWithFileAndAuth(
        ApiConfig.profileUpdateEndpoint,
        fields: {
          'full_name': fullName.trim(),
          'gender': gender.trim().toLowerCase(),
          'dob': dob.trim(),
          'current_address': address.trim(),
          ...profileLocationFields(city: city, locality: locality),
        },
        filePath: (filePath != null && filePath.isNotEmpty) ? filePath : null,
        fileFieldName: 'profile_photo',
      );
      if (response != null && response['success'] == true) {
        final data = response['data'];
        if (data is Map) {
          mergeAuthOrProfileResponse(Map<dynamic, dynamic>.from(data));
        }
        persistSelection(city: city, locality: locality);
        final apiTehsilId = data is Map
            ? UserStorage().extractLocalityIdFromPayload(
                Map<dynamic, dynamic>.from(data),
              )
            : null;
        if (apiTehsilId != null && apiTehsilId > 0) {
          UserStorage().clearPendingLocation();
        }
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// After login/register — ensure server profile has saved tehsil.
  static Future<void> ensureServerHasLocation(ApiService api) async {
    final storage = UserStorage();
    storage.applyPendingLocationIfMissing(mobile: storage.mobile);
    if (storage.cityId <= 0 || storage.localityId <= 0) return;

    Map<dynamic, dynamic>? profileData;
    try {
      final profileRes = await api.getWithAuth(ApiConfig.profileEndpoint);
      if (profileRes != null && profileRes['success'] == true) {
        final data = profileRes['data'];
        if (data is Map) {
          profileData = Map<dynamic, dynamic>.from(data);
          mergeAuthOrProfileResponse(profileData);
        }
      }
    } catch (_) {}

    final apiTehsilId = profileData != null
        ? storage.extractLocalityIdFromPayload(profileData)
        : null;
    if (apiTehsilId != null && apiTehsilId > 0) {
      storage.clearPendingLocation();
      return;
    }

    final city = CityItem(
      id: storage.cityId,
      name: storage.cityName.isNotEmpty
          ? storage.cityName
          : 'City #${storage.cityId}',
    );
    final locality = LocalityItem(
      id: storage.localityId,
      name: storage.localityName.isNotEmpty
          ? storage.localityName
          : storage.localityName,
      type: storage.localityType.isNotEmpty ? storage.localityType : 'tehsil',
      label: storage.localityName.isNotEmpty
          ? storage.localityName
          : 'Tehsil #${storage.localityId}',
      cityId: storage.cityId,
    );

    await syncToServer(
      api,
      fullName: storage.fullName,
      gender: storage.gender.isNotEmpty ? storage.gender : 'male',
      dob: storage.dob,
      address: storage.address,
      city: city,
      locality: locality,
    );
  }

  static CityItem? cityFromStorage() {
    final storage = UserStorage();
    if (storage.cityId <= 0 && storage.cityName.isEmpty) return null;
    return CityItem(
      id: storage.cityId,
      name: storage.cityName.isNotEmpty
          ? storage.cityName
          : 'City #${storage.cityId}',
    );
  }

  static LocalityItem? localityFromStorage() {
    final storage = UserStorage();
    if (storage.localityId <= 0 && storage.localityName.isEmpty) return null;
    final label = storage.localityName.isNotEmpty
        ? storage.localityName
        : 'Tehsil #${storage.localityId}';
    return LocalityItem(
      id: storage.localityId,
      name: label,
      type: storage.localityType.isNotEmpty ? storage.localityType : 'tehsil',
      label: label,
      cityId: storage.cityId,
    );
  }
}
