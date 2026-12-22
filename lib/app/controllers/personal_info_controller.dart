import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/education_type_change_model.dart';
import '../data/location_models.dart';
import '../data/user_storage.dart';
import '../services/education_type_change_helper.dart';
import '../services/location_sync.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';
import '../utils/personal_info_validators.dart';
import '../utils/profile_photo_helper.dart';
import '../routes/app_pages.dart';
import 'account_controller.dart';
import 'home_controller.dart';

class PersonalInfoController extends GetxController {
  final fullNameController = TextEditingController();
  final mobileController   = TextEditingController();
  final dobController      = TextEditingController();
  final addressController  = TextEditingController();

  final selectedGender = 'Male'.obs;
  final userType        = ''.obs;
  final isLoading       = false.obs;
  final isLoadingCities = false.obs;
  final isLoadingLocalities = false.obs;
  final imagePath       = ''.obs;
  final profilePhotoUrl = ''.obs;
  final errorMessage    = ''.obs;
  final isSwitchingUserType = false.obs;
  final Rxn<EducationTypeChange> educationTypeChange =
      Rxn<EducationTypeChange>();

  // Per-field validation errors
  final fullNameError = ''.obs;
  final dobError      = ''.obs;
  final addressError  = ''.obs;
  final cityError     = ''.obs;
  final localityError = ''.obs;
  final photoError    = ''.obs;

  final RxList<CityItem> cityList = <CityItem>[].obs;
  final RxList<LocalityItem> localityList = <LocalityItem>[].obs;
  final Rx<CityItem?> selectedCity = Rx<CityItem?>(null);
  final Rx<LocalityItem?> selectedLocality = Rx<LocalityItem?>(null);

  DateTime? _selectedDob;
  final _apiService = ApiService();

  @override
  void onInit() {
    super.onInit();
    _loadFromStorage();
    _applyStoredLocationImmediately();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    await _loadCities();
    await _prefillLocationFromStorage();
    await fetchProfile();
    _highlightMissingIfInCompletionFlow();
  }

  /// When opened from "Update Now", keep red borders on empty required fields
  /// so the user can find what to fill without guessing.
  void _highlightMissingIfInCompletionFlow() {
    if (!ProfileCompletionFlow.isActive) return;

    final hinted =
        ProfileCompletionFlow.missingFieldsForRoute(Routes.personalInfo);
    final target = hinted.isNotEmpty
        ? hinted.toSet()
        : <String>{
            if (!hasProfilePhoto) 'profile_photo',
            if (fullNameController.text.trim().isEmpty) 'full_name',
            if (!PersonalInfoValidators.hasDob(
              selectedDob: _selectedDob,
              dobText: dobController.text,
            ))
              'date_of_birth',
            if (selectedGender.value.trim().isEmpty) 'gender',
            if (addressController.text.trim().isEmpty) 'address',
            if (selectedCity.value == null) 'city',
            if (selectedLocality.value == null) 'locality',
          };

    if (target.isEmpty) return;

    fullNameError.value = '';
    dobError.value = '';
    addressError.value = '';
    cityError.value = '';
    localityError.value = '';
    photoError.value = '';

    String? firstError;
    if (target.contains('profile_photo') && !hasProfilePhoto) {
      photoError.value = 'profile_photo_required'.tr;
      firstError ??= 'photo';
    }
    if (target.contains('full_name') &&
        fullNameController.text.trim().isEmpty) {
      fullNameError.value = 'full_name_required'.tr;
      firstError ??= 'full_name';
    }
    if (target.contains('date_of_birth') &&
        !PersonalInfoValidators.hasDob(
          selectedDob: _selectedDob,
          dobText: dobController.text,
        )) {
      dobError.value = 'please_select_dob'.tr;
      firstError ??= 'dob';
    }
    if (target.contains('address') && addressController.text.trim().isEmpty) {
      addressError.value = 'address_required'.tr;
      firstError ??= 'address';
    }
    if (target.contains('city') && selectedCity.value == null) {
      cityError.value = 'please_select_city'.tr;
      firstError ??= 'city';
    }
    if (target.contains('locality') && selectedLocality.value == null) {
      localityError.value = 'please_select_locality'.tr;
      firstError ??= 'locality';
    }

    if (firstError != null) {
      _goToField(firstError);
    }
  }

  void _loadFromStorage({bool overwriteEmptyOnly = false}) {
    final s = UserStorage();
    if (!overwriteEmptyOnly || fullNameController.text.trim().isEmpty) {
      if (s.fullName.isNotEmpty) fullNameController.text = s.fullName;
    }
    if (s.mobileDigits.isNotEmpty) {
      mobileController.text = s.mobileDigits;
    }
    if (!overwriteEmptyOnly || dobController.text.trim().isEmpty) {
      if (s.displayDob.isNotEmpty) dobController.text = s.displayDob;
    }
    if (!overwriteEmptyOnly || addressController.text.trim().isEmpty) {
      if (s.address.isNotEmpty) addressController.text = s.address;
    }
    if (!overwriteEmptyOnly || selectedGender.value == 'Male') {
      if (s.displayGender.isNotEmpty) selectedGender.value = s.displayGender;
    }
    if (!overwriteEmptyOnly || userType.value.isEmpty) {
      if (s.userType.isNotEmpty) userType.value = s.userType;
    }
    if (!overwriteEmptyOnly || profilePhotoUrl.value.isEmpty) {
      if (s.profilePhoto.isNotEmpty) profilePhotoUrl.value = s.profilePhoto;
    }
  }

  Future<void> fetchProfile() async {
    final prevSelectedLocality = selectedLocality.value;
    try {
      final response = await _apiService.getWithAuth(ApiConfig.profileEndpoint);
      if (response != null && response['success'] == true) {
        final data = response['data'];
        int? apiTehsilId;
        if (data is Map) {
          final map = Map<dynamic, dynamic>.from(data);
          apiTehsilId = UserStorage().extractLocalityIdFromPayload(map);
          LocationSync.mergeAuthOrProfileResponse(map);
        }
        educationTypeChange.value =
            EducationTypeChange.fromResponseData(data);
        _loadFromStorage(overwriteEmptyOnly: true);
        await _prefillLocationFromStorage();
        if (selectedLocality.value == null && prevSelectedLocality != null) {
          selectedLocality.value = prevSelectedLocality;
          _selectLocalityFromList(
            localityList,
            preselectLocalityId: prevSelectedLocality.id,
          );
        }
        final apiMissingTehsil = apiTehsilId == null || apiTehsilId <= 0;
        if (apiMissingTehsil) {
          await _syncLocationToServer();
        }
      }
    } catch (_) {
      await _prefillLocationFromStorage();
    }
  }

  Future<void> switchUserType(String targetType) async {
    final change = educationTypeChange.value;
    if (change == null || isSwitchingUserType.value) return;

    isSwitchingUserType.value = true;
    try {
      final ok = await EducationTypeChangeHelper.confirmAndSwitch(
        api: _apiService,
        change: change,
        targetType: targetType,
        onUpdated: (updated) => educationTypeChange.value = updated,
      );
      if (ok) {
        _loadFromStorage();
        // Refresh flags from profile after switch
        await fetchProfile();
      }
    } finally {
      isSwitchingUserType.value = false;
    }
  }

  Future<void> _loadCities({String? search}) async {
    isLoadingCities.value = true;
    try {
      cityList.value = await LocationApi.fetchCities(_apiService, search: search);
    } catch (_) {
    } finally {
      isLoadingCities.value = false;
    }
  }

  Future<List<CityItem>> searchCities(String query) {
    return LocationApi.fetchCities(_apiService, search: query);
  }

  Future<void> _loadLocalities(
    int cityId, {
    String? search,
    int preselectLocalityId = 0,
    bool autoSelect = false,
  }) async {
    isLoadingLocalities.value = true;
    localityList.clear();
    try {
      localityList.value = await LocationApi.fetchLocalities(
        _apiService,
        cityId,
        search: search,
      );
      // Autofill only on initial load / profile fetch — not after city change.
      if (autoSelect || preselectLocalityId > 0) {
        _selectLocalityFromList(
          localityList,
          preselectLocalityId: preselectLocalityId,
        );
      }
    } catch (_) {
    } finally {
      isLoadingLocalities.value = false;
    }
  }

  Future<List<LocalityItem>> searchLocalities(String query) async {
    final cityId = selectedCity.value?.id;
    if (cityId == null || cityId <= 0) return [];
    return LocationApi.fetchLocalities(_apiService, cityId, search: query);
  }

  /// Ensure tehsil list is loaded before opening the picker (handles stale/empty lists).
  Future<void> prepareLocalitiesForPicker() async {
    final city = selectedCity.value;
    if (city == null || city.id <= 0) return;
    if (isLoadingLocalities.value) {
      while (isLoadingLocalities.value) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return;
    }
    if (localityList.isNotEmpty) return;
    await _loadLocalities(
      city.id,
      preselectLocalityId: UserStorage().localityId,
      autoSelect: true,
    );
  }

  void _selectLocalityFromList(
    List<LocalityItem> items, {
    int preselectLocalityId = 0,
  }) {
    final storage = UserStorage();
    final idToSelect =
        preselectLocalityId > 0 ? preselectLocalityId : storage.localityId;
    if (idToSelect > 0) {
      final byId = items.firstWhereOrNull((l) => l.id == idToSelect);
      if (byId != null) {
        selectedLocality.value = byId;
        return;
      }
    }

    final storedName = storage.localityName.trim().toLowerCase();
    if (storedName.isNotEmpty) {
      final byName = items.firstWhereOrNull(
        (l) =>
            l.label.trim().toLowerCase() == storedName ||
            l.name.trim().toLowerCase() == storedName,
      );
      if (byName != null) {
        selectedLocality.value = byName;
        return;
      }
    }

    // List miss (pagination / API shape) — still show signup tehsil.
    if (idToSelect > 0) {
      final label = storage.localityName.isNotEmpty
          ? storage.localityName
          : (selectedLocality.value?.label ?? 'Tehsil #$idToSelect');
      final fallback = LocalityItem(
        id: idToSelect,
        name: label,
        type: storage.localityType.isNotEmpty
            ? storage.localityType
            : 'tehsil',
        label: label,
        cityId: selectedCity.value?.id ?? storage.cityId,
      );
      if (!items.any((l) => l.id == fallback.id)) {
        localityList.insert(0, fallback);
      }
      selectedLocality.value = fallback;
      return;
    }

    // Name-only tehsil saved locally (API returned name but not id).
    if (storedName.isNotEmpty) {
      final label = storage.localityName.trim();
      final fallback = LocalityItem(
        id: selectedLocality.value?.id ?? 0,
        name: label,
        type: storage.localityType.isNotEmpty
            ? storage.localityType
            : 'tehsil',
        label: label,
        cityId: selectedCity.value?.id ?? storage.cityId,
      );
      if (!items.any(
        (l) => l.label.trim().toLowerCase() == storedName,
      )) {
        localityList.insert(0, fallback);
      }
      selectedLocality.value = fallback;
      return;
    }

    if (selectedLocality.value != null) {
      final current = selectedLocality.value!;
      if (current.id > 0 && !items.any((l) => l.id == current.id)) {
        localityList.insert(0, current);
      } else if (current.label.trim().isNotEmpty &&
          !items.any(
            (l) =>
                l.label.trim().toLowerCase() ==
                current.label.trim().toLowerCase(),
          )) {
        localityList.insert(0, current);
      }
    }
  }

  /// Push saved city/tehsil to server when profile GET omits tehsil.
  Future<void> _syncLocationToServer() async {
    final city = selectedCity.value ?? LocationSync.cityFromStorage();
    final locality = selectedLocality.value ?? LocationSync.localityFromStorage();
    if (city == null || locality == null || locality.id <= 0) return;

    final storage = UserStorage();
    final dobForApi = _dobForApi(storage.dob);
    final synced = await LocationSync.syncToServer(
      _apiService,
      fullName: fullNameController.text.trim().isNotEmpty
          ? fullNameController.text.trim()
          : storage.fullName,
      gender: selectedGender.value,
      dob: dobForApi,
      address: addressController.text.trim().isNotEmpty
          ? addressController.text.trim()
          : storage.address,
      city: city,
      locality: locality,
      filePath: imagePath.value.isNotEmpty ? imagePath.value : null,
    );
    if (synced) {
      await _prefillLocationFromStorage();
    }
  }

  String _dobForApi(String fallbackIso) {
    try {
      if (_selectedDob != null) {
        return DateFormat('yyyy-MM-dd').format(_selectedDob!);
      }
      if (dobController.text.isNotEmpty) {
        final parsed = DateFormat('dd/MM/yyyy').parse(dobController.text);
        return DateFormat('yyyy-MM-dd').format(parsed);
      }
    } catch (_) {}
    return fallbackIso;
  }

  void _applyStoredLocationImmediately() {
    final storage = UserStorage();
    if ((storage.cityId > 0 || storage.cityName.isNotEmpty) &&
        selectedCity.value == null) {
      selectedCity.value = CityItem(
        id: storage.cityId,
        name: storage.cityName.isNotEmpty
            ? storage.cityName
            : 'City #${storage.cityId}',
      );
    }
    if ((storage.localityId > 0 || storage.localityName.isNotEmpty) &&
        selectedLocality.value == null) {
      final label = storage.localityName.isNotEmpty
          ? storage.localityName
          : 'Tehsil #${storage.localityId}';
      selectedLocality.value = LocalityItem(
        id: storage.localityId,
        name: label,
        type: storage.localityType,
        label: label,
        cityId: storage.cityId,
      );
    }
  }

  Future<void> _prefillLocationFromStorage() async {
    final storage = UserStorage();
    final storedCityId = storage.cityId;
    if (storedCityId <= 0 && storage.cityName.isEmpty) return;

    _applyStoredLocationImmediately();

    if (cityList.isEmpty) {
      await _loadCities();
    }

    CityItem? cityMatch =
        cityList.firstWhereOrNull((c) => c.id == storedCityId);
    if (cityMatch == null && storage.cityName.isNotEmpty) {
      final cityName = storage.cityName.trim().toLowerCase();
      cityMatch = cityList.firstWhereOrNull(
        (c) => c.name.trim().toLowerCase() == cityName,
      );
    }

    // City missing from list — still show signup city for autofill.
    if (cityMatch == null && storedCityId > 0) {
      cityMatch = selectedCity.value ??
          CityItem(
            id: storedCityId,
            name: storage.cityName.isNotEmpty
                ? storage.cityName
                : 'City #$storedCityId',
          );
      if (!cityList.any((c) => c.id == cityMatch!.id)) {
        cityList.insert(0, cityMatch);
      }
    }

    if (cityMatch != null) {
      selectedCity.value = cityMatch;
      await _loadLocalities(
        cityMatch.id,
        preselectLocalityId: storage.localityId,
        autoSelect: true,
      );
    }
  }

  void onCitySelected(CityItem city) {
    final cityChanged = selectedCity.value?.id != city.id;
    selectedCity.value = city;
    cityError.value = '';

    // City change → clear tehsil so user picks one for the new city.
    if (cityChanged) {
      selectedLocality.value = null;
      localityList.clear();
      localityError.value = '';
      _loadLocalities(city.id); // no autofill from storage
    }
  }

  bool get hasProfilePhoto =>
      imagePath.value.trim().isNotEmpty ||
      profilePhotoUrl.value.trim().isNotEmpty;

  Future<void> pickImage(ImageSource source) async {
    final path = await ProfilePhotoHelper.pickAndCrop(
      source: source,
      closeSheetFirst: true,
    );
    if (path != null) {
      imagePath.value = path;
      photoError.value = '';
    }
  }

  Future<void> pickDob(BuildContext context) async {
    DateTime initial = DateTime(1995, 1, 1);
    if (_selectedDob != null) {
      initial = _selectedDob!;
    } else if (dobController.text.isNotEmpty) {
      try {
        initial = DateFormat('dd/MM/yyyy').parse(dobController.text);
      } catch (_) {}
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      _selectedDob = picked;
      dobController.text = DateFormat('dd/MM/yyyy').format(picked);
      dobError.value = '';
    }
  }

  void saveChanges() {
    errorMessage.value = '';
    fullNameError.value = '';
    dobError.value = '';
    addressError.value = '';
    cityError.value = '';
    localityError.value = '';
    photoError.value = '';

    String? firstError;

    if (!hasProfilePhoto) {
      photoError.value = 'profile_photo_required'.tr;
      firstError = 'photo';
    }

    final errors = PersonalInfoValidators.validate(
      fullName: fullNameController.text,
      hasDob: PersonalInfoValidators.hasDob(
        selectedDob: _selectedDob,
        dobText: dobController.text,
      ),
      address: addressController.text,
      hasCity: selectedCity.value != null,
      hasLocality: selectedLocality.value != null,
    );
    if (errors.containsKey('full_name')) {
      fullNameError.value = errors['full_name']!.tr;
      firstError ??= 'full_name';
    }
    if (errors.containsKey('dob')) {
      dobError.value = errors['dob']!.tr;
      firstError ??= 'dob';
    }
    if (errors.containsKey('address')) {
      addressError.value = errors['address']!.tr;
      firstError ??= 'address';
    }
    if (errors.containsKey('city')) {
      cityError.value = errors['city']!.tr;
      firstError ??= 'city';
    }
    if (errors.containsKey('locality')) {
      localityError.value = errors['locality']!.tr;
      firstError ??= 'locality';
    }

    if (firstError != null) {
      _goToField(firstError);
      return;
    }
    _callUpdateApi();
  }

  final photoFieldKey = GlobalKey();
  final fullNameFieldKey = GlobalKey();
  final dobFieldKey = GlobalKey();
  final addressFieldKey = GlobalKey();
  final cityFieldKey = GlobalKey();
  final localityFieldKey = GlobalKey();

  final fullNameFocus = FocusNode();
  final addressFocus = FocusNode();

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'photo': photoFieldKey,
      'full_name': fullNameFieldKey,
      'dob': dobFieldKey,
      'address': addressFieldKey,
      'city': cityFieldKey,
      'locality': localityFieldKey,
    };
    final focusMap = <String, FocusNode>{
      'full_name': fullNameFocus,
      'address': addressFocus,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FormFocusHelper.goTo(key: map[id], focusNode: focusMap[id]);
    });
  }

  Future<void> _callUpdateApi() async {
    isLoading.value = true;
    try {
      String dobForApi = '';
      try {
        if (_selectedDob != null) {
          dobForApi = DateFormat('yyyy-MM-dd').format(_selectedDob!);
        } else if (dobController.text.isNotEmpty) {
          final parsed = DateFormat('dd/MM/yyyy').parse(dobController.text);
          dobForApi = DateFormat('yyyy-MM-dd').format(parsed);
        }
      } catch (_) {}

      final fields = {
        'full_name':       fullNameController.text.trim(),
        'gender':          selectedGender.value.toLowerCase(),
        'dob':             dobForApi,
        'current_address': addressController.text.trim(),
        ...profileLocationFields(
          city: selectedCity.value!,
          locality: selectedLocality.value!,
        ),
      };

      final response = await _apiService.postMultipartWithFileAndAuth(
        ApiConfig.profileUpdateEndpoint,
        fields: fields,
        filePath: imagePath.value.isNotEmpty ? imagePath.value : null,
        fileFieldName: 'profile_photo',
      );

      isLoading.value = false;

      if (response != null && response['success'] == true) {
        final data = response['data'];
        if (data is Map) {
          LocationSync.mergeAuthOrProfileResponse(
            Map<dynamic, dynamic>.from(data),
          );
        }
        if (imagePath.value.isNotEmpty) {
          UserStorage().ensureProfilePhoto(imagePath.value);
        }
        LocationSync.persistSelection(
          city: selectedCity.value!,
          locality: selectedLocality.value!,
        );
        profilePhotoUrl.value = UserStorage().profilePhoto;
        try { Get.find<AccountController>().refreshFromStorage(); } catch (_) {}
        try {
          final home = Get.find<HomeController>();
          home.refreshFromStorage();
          home.fetchProfileCompletion();
        } catch (_) {}
        final successMsg = response['message']?.toString().trim();
        AppUtils.closeDialog();
        final continued = await ProfileCompletionFlow.completeCurrentSection(
          Routes.personalInfo,
        );
        if (!continued) {
          Get.back();
        }
        AppUtils.showSuccess(
          (successMsg != null &&
                  successMsg.isNotEmpty &&
                  successMsg.toLowerCase() != 'null')
              ? successMsg
              : 'profile_updated'.tr,
        );
      } else if (response != null) {
        errorMessage.value = AppUtils.apiErrorMessage(
          response,
          fallbackKey: 'update_failed',
        );
      } else {
        errorMessage.value = 'no_server_response'.tr;
      }
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = AppUtils.sanitizeErrorMessage(
        e.toString(),
        fallbackKey: 'update_failed',
      );
    }
  }

  @override
  void onClose() {
    fullNameFocus.dispose();
    addressFocus.dispose();
    fullNameController.dispose();
    mobileController.dispose();
    dobController.dispose();
    addressController.dispose();
    super.onClose();
  }
}
