import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/location_models.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/location_sync.dart';
import '../themes/app_colors.dart';
import '../utils/mobile_input_utils.dart';
import '../utils/app_utils.dart';
import '../utils/form_focus_helper.dart';
import '../utils/personal_info_validators.dart';
import '../utils/profile_photo_helper.dart';
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';

class CreateProfileController extends GetxController {
  final fullNameController = TextEditingController();
  final addressController = TextEditingController();
  final dobController = TextEditingController();
  final mobileController = TextEditingController();

  final RxString selectedUserType = ''.obs;
  final RxString selectedGender = 'Male'.obs;

  final RxList<CityItem> cityList = <CityItem>[].obs;
  final RxList<LocalityItem> localityList = <LocalityItem>[].obs;
  final Rx<CityItem?> selectedCity = Rx<CityItem?>(null);
  final Rx<LocalityItem?> selectedLocality = Rx<LocalityItem?>(null);

  final RxString profileImagePath = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingCities = false.obs;
  final RxBool isLoadingLocalities = false.obs;
  final RxString errorMessage = ''.obs;

  // Per-field validation errors
  final RxString userTypeError = ''.obs;
  final RxString fullNameError = ''.obs;
  final RxString dobError = ''.obs;
  final RxString addressError = ''.obs;
  final RxString cityError = ''.obs;
  final RxString localityError = ''.obs;

  DateTime? _selectedDob;

  final ApiService _apiService = ApiService();

  final userTypes = ['educated', 'uneducated'];

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    mobileController.text =
        MobileInputUtils.finalizeIndianMobile(args['phone']?.toString());
    loadCities();
  }

  Future<void> loadCities({String? search}) async {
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

  Future<void> loadLocalities(int cityId, {String? search}) async {
    isLoadingLocalities.value = true;
    localityList.clear();
    selectedLocality.value = null;
    try {
      localityList.value = await LocationApi.fetchLocalities(
        _apiService,
        cityId,
        search: search,
      );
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

  void onCitySelected(CityItem city) {
    selectedCity.value = city;
    selectedLocality.value = null;
    localityList.clear();
    loadLocalities(city.id);
  }

  void pickDob(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF2456AE)),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _selectedDob = picked;
      dobController.text = DateFormat('dd/MM/yyyy').format(picked);
    }
  }

  Future<void> pickProfilePhoto() async {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'upload_profile_photo'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _PhotoSourceOption(
                  icon: Icons.camera_alt_rounded,
                  label: 'camera'.tr,
                  onTap: () => _pickFrom(ImageSource.camera),
                ),
                _PhotoSourceOption(
                  icon: Icons.photo_library_rounded,
                  label: 'gallery'.tr,
                  onTap: () => _pickFrom(ImageSource.gallery),
                ),
              ],
            ),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  Future<void> _pickFrom(ImageSource source) async {
    final path = await ProfilePhotoHelper.pickAndCrop(
      source: source,
      closeSheetFirst: true,
    );
    if (path != null) {
      profileImagePath.value = path;
    }
  }

  final fullNameFieldKey = GlobalKey();
  final dobFieldKey = GlobalKey();
  final addressFieldKey = GlobalKey();
  final cityFieldKey = GlobalKey();
  final localityFieldKey = GlobalKey();
  final userTypeFieldKey = GlobalKey();

  final fullNameFocus = FocusNode();
  final addressFocus = FocusNode();

  bool _validate() {
    errorMessage.value = '';
    userTypeError.value = '';
    fullNameError.value = '';
    dobError.value = '';
    addressError.value = '';
    cityError.value = '';
    localityError.value = '';

    String? firstError;
    if (selectedUserType.value.isEmpty) {
      userTypeError.value = 'please_select_user_type'.tr;
      firstError ??= 'user_type';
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
      return false;
    }
    return true;
  }

  void _goToField(String id) {
    final map = <String, GlobalKey>{
      'user_type': userTypeFieldKey,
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

  void submit() {
    if (!_validate()) return;
    _callRegisterApi();
  }

  Future<void> _callRegisterApi() async {
    isLoading.value = true;
    try {
      final dobFormatted = DateFormat('yyyy-MM-dd').format(_selectedDob!);
      final fields = <String, String>{
        'mobile': mobileController.text.trim(),
        'user_type': selectedUserType.value,
        'full_name': fullNameController.text.trim(),
        'gender': selectedGender.value.toLowerCase(),
        'dob': dobFormatted,
        'current_address': addressController.text.trim(),
        ...profileLocationFields(
          city: selectedCity.value!,
          locality: selectedLocality.value!,
        ),
        'purpose': 'register',
        'email': '',
      };

      final response = await _apiService.postMultipartWithFile(
        ApiConfig.registerEndpoint,
        fields: fields,
        filePath: profileImagePath.value.isNotEmpty
            ? profileImagePath.value
            : null,
        fileFieldName: 'profile_photo',
      );

      isLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        LocationSync.mergeAuthOrProfileResponse(
          Map<dynamic, dynamic>.from(data),
        );
        SessionManager.setActive(AccountType.user);
        LocationSync.persistSelection(
          city: selectedCity.value!,
          locality: selectedLocality.value!,
          mobile: mobileController.text.trim(),
        );
        if (profileImagePath.value.isNotEmpty) {
          UserStorage().ensureProfilePhoto(profileImagePath.value);
        }
        await LocationSync.syncToServer(
          _apiService,
          fullName: fullNameController.text.trim(),
          gender: selectedGender.value,
          dob: dobFormatted,
          address: addressController.text.trim(),
          city: selectedCity.value!,
          locality: selectedLocality.value!,
          filePath: profileImagePath.value.isNotEmpty
              ? profileImagePath.value
              : null,
        );

        AppUtils.showSuccess(
            (response['message'] ?? 'registration_success'.tr)
                .toString());
        Get.offAllNamed(Routes.home);
      } else if (response != null && response is Map) {
        errorMessage.value = (response['message'] ?? 'registration_failed'.tr)
            .toString();
      } else {
        errorMessage.value = 'invalid_server_response'.tr;
      }
    } catch (e) {
      isLoading.value = false;
      final errStr = e.toString();
      if (errStr.contains('No internet')) {
        errorMessage.value =
            'no_internet'.tr;
      } else if (errStr.contains('422') || errStr.contains('Unprocessable')) {
        errorMessage.value = 'invalid_data'.tr;
      } else if (errStr.contains('500') || errStr.contains('Server Error')) {
        errorMessage.value = 'server_error_try_later'.tr;
      } else {
        errorMessage.value = errStr.isNotEmpty
            ? errStr
            : 'registration_failed'.tr;
      }
    }
  }

  @override
  void onClose() {
    fullNameFocus.dispose();
    addressFocus.dispose();
    fullNameController.dispose();
    addressController.dispose();
    dobController.dispose();
    mobileController.dispose();
    super.onClose();
  }
}

class _PhotoSourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoSourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EFF8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
    );
  }
}
