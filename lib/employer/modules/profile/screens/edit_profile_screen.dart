import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/base_controller.dart';
import '../../../network/api_exception.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/profile_repository.dart';
import '../../../storage/app_preferences.dart';
import '../../../utils/image_pick_crop.dart';
import '../../../utils/validators.dart';
import '../../../utils/profile_sync.dart';
import '../../../utils/form_focus_helper.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/common_text_field.dart';
import '../../../widgets/city_locality_picker.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/app_navigator.dart';

// ─── Controller ─────────────────────────────────────────────────────────────

class EditProfileController extends BaseController {
  final _repo = ProfileRepository();
  final _authRepo = AuthRepository();
  final locationPicker = CityLocalityPickerController();

  final nameCtrl = TextEditingController();
  final mobileCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final locationSectionKey = GlobalKey();
  final _photoFile = Rxn<File>();
  File? get photoFile => _photoFile.value;

  final photoUrl = RxnString();
  final displayName = RxString('');
  final displayMobile = RxString('');
  final isLoadingProfile = false.obs;
  var _hasUserEditedForm = false;

  void markFormEdited() => _hasUserEditedForm = true;

  void _setControllerText(
    TextEditingController controller,
    String value, {
    required bool overwrite,
  }) {
    final incoming = value.trim();
    if (overwrite || !_hasUserEditedForm || controller.text.trim().isEmpty) {
      controller.text = incoming;
    }
  }

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final cached = AppPreferences.getUserData() ?? {};
    await _applyUserData(cached, overwrite: true);
    isLoadingProfile.value = true;
    try {
      final result = await _authRepo.getEmployerProfileRaw();
      if (result.success && result.data != null) {
        // Re-read prefs — dashboard may have updated cache after first apply.
        final latest = AppPreferences.getUserData() ?? cached;
        final merged = ProfileSync.mergeUserData(latest, result.data!);
        AppPreferences.saveUserData(merged);
        await _applyUserData(merged, overwrite: false);
      }
    } catch (_) {
      // Keep cached values if API fails
    } finally {
      isLoadingProfile.value = false;
    }
  }

  Future<void> _applyUserData(
    Map<String, dynamic> d, {
    required bool overwrite,
  }) async {
    // Profile APIs sometimes nest fields under `employer`.
    final source = ProfileSync.normalizeLocationFields(
      d['employer'] is Map
          ? <String, dynamic>{
              ...d,
              ...Map<String, dynamic>.from(d['employer'] as Map),
            }
          : d,
    );

    _setControllerText(
      nameCtrl,
      (source['name'] as String? ??
              source['full_name'] as String? ??
              source['display_name'] as String? ??
              '')
          .trim(),
      overwrite: overwrite,
    );
    final rawMobile = source['mobile'] as String? ?? '';
    _setControllerText(
      mobileCtrl,
      rawMobile.startsWith('+91')
          ? rawMobile.replaceFirst(RegExp(r'^\+91\s*'), '').trim()
          : rawMobile.trim(),
      overwrite: overwrite,
    );
    _setControllerText(
      emailCtrl,
      (source['email'] as String? ?? '').trim(),
      overwrite: overwrite,
    );
    _setControllerText(
      addressCtrl,
      (source['address'] as String? ?? '').trim(),
      overwrite: overwrite,
    );
    final rawPhoto = (source['profile_photo'] as String? ??
            source['company_logo'] as String? ??
            '')
        .trim();
    photoUrl.value = rawPhoto.isEmpty ? null : rawPhoto;
    displayName.value = nameCtrl.text;
    displayMobile.value = mobileCtrl.text;

    final cityId = parseLocationId(source['city_id']) ??
        parseLocationId(source['city']);
    // Resolve each key separately — a string/name in `locality` must not
    // block `tehsil_id` (?? chain would skip it).
    final localityId = parseLocationId(source['locality_id']) ??
        parseLocationId(source['tehsil_id']) ??
        parseLocationId(source['village_id']) ??
        parseLocationId(source['locality']) ??
        parseLocationId(source['tehsil']) ??
        parseLocationId(source['village']);
    final cityName = locationNameOf(source['city']) ??
        locationNameOf(source['city_name']);
    final localityName = locationNameOf(source['locality']) ??
        locationNameOf(source['locality_name']) ??
        locationNameOf(source['tehsil']) ??
        locationNameOf(source['tehsil_name']) ??
        locationNameOf(source['village']) ??
        locationNameOf(source['village_name']);

    // Keep already-filled tehsil if this payload has city but no locality
    // (API often returns city only and would otherwise wipe autofill).
    final prevLocality = locationPicker.selectedLocality.value;
    final prevCityId = locationPicker.cityId;
    final incomingHasLocality = localityId != null ||
        (localityName != null && localityName.trim().isNotEmpty);

    if (!incomingHasLocality &&
        prevLocality != null &&
        (cityId == null || prevCityId == null || cityId == prevCityId)) {
      if (cityId != null || (cityName != null && cityName.isNotEmpty)) {
        await locationPicker.initialize(
          cityId: cityId ?? prevCityId,
          cityName: cityName,
          localityId: parseLocationId(prevLocality),
          localityName: locationNameOf(prevLocality),
        );
      }
      if (locationPicker.selectedLocality.value == null) {
        locationPicker.selectedLocality.value =
            Map<String, dynamic>.from(prevLocality);
      }
      return;
    }

    await locationPicker.initialize(
      cityId: cityId,
      cityName: cityName,
      localityId: localityId,
      localityName: localityName,
    );

    // Safety net (same as create-job): keep visible tehsil even if list match missed.
    if (locationPicker.selectedCity.value != null &&
        locationPicker.selectedLocality.value == null &&
        incomingHasLocality) {
      final name = (localityName ?? '').trim();
      locationPicker.selectedLocality.value = {
        if (localityId != null) 'id': localityId,
        'name': name.isNotEmpty
            ? name
            : (localityId != null ? 'Locality #$localityId' : name),
        if (name.isNotEmpty) 'label': name,
        'type': source['locality_type']?.toString() ?? 'tehsil',
      };
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    mobileCtrl.dispose();
    emailCtrl.dispose();
    addressCtrl.dispose();
    super.onClose();
  }

  Future<void> pickPhoto(ImageSource source) async {
    final file = await ImagePickCrop.pickAndCrop(
      source: source,
      title: TKeys.cropProfilePhoto.tr,
    );
    if (file != null) _photoFile.value = file;
  }

  Future<void> saveProfile() async {
    if (!FormFocusHelper.validateAndFocus(formKey)) return;
    if (!locationPicker.validateAll()) {
      FormFocusHelper.scrollTo(locationSectionKey.currentContext);
      return;
    }
    setLoading();
    try {
      final result = await _repo.updatePersonalInfo(
        name: nameCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        mobile: mobileCtrl.text.trim(),
        address: addressCtrl.text.trim(),
        cityId: locationPicker.cityId,
        localityId: locationPicker.localityId,
        localityType: locationPicker.localityType,
        photoFile: _photoFile.value,
      );
      setSuccess();
      if (result.success) {
        final msg = result.message.isNotEmpty
            ? result.message
            : TKeys.profileUpdatedSuccess.tr;

        try {
          final d = result.data;
          final updatedName =
              (d?['name'] ?? d?['full_name'] ?? nameCtrl.text.trim())
                  .toString()
                  .trim();
          final updatedEmail =
              (d?['email'] ?? emailCtrl.text.trim()).toString().trim();
          final updatedAddress =
              (d?['address'] ?? addressCtrl.text.trim()).toString().trim();
          final updatedPhoto = (d?['profile_photo'] as String?)?.trim();
          final cityMap = locationPicker.selectedCity.value != null
              ? Map<String, dynamic>.from(locationPicker.selectedCity.value!)
              : null;
          final localityMap = locationPicker.selectedLocality.value != null
              ? Map<String, dynamic>.from(
                  locationPicker.selectedLocality.value!,
                )
              : null;

          final current = Map<String, dynamic>.from(
            AppPreferences.getUserData() ?? {},
          );
          current['name'] = updatedName;
          current['full_name'] = d?['full_name'] ?? updatedName;
          current['display_name'] = updatedName;
          current['email'] = updatedEmail;
          current['mobile'] = d?['mobile'] ?? current['mobile'];
          current['address'] = updatedAddress;
          if (locationPicker.cityId != null) {
            current['city_id'] = locationPicker.cityId;
          }
          if (locationPicker.localityId != null) {
            current['locality_id'] = locationPicker.localityId;
            current['tehsil_id'] = locationPicker.localityId;
          }
          if (locationPicker.localityType != null) {
            current['locality_type'] = locationPicker.localityType;
          }
          if (cityMap != null) current['city'] = cityMap;
          if (localityMap != null) {
            current['locality'] = localityMap;
            current['tehsil'] = localityMap;
          }
          current['mobile_display'] =
              d?['mobile_display'] ?? current['mobile_display'];
          if (updatedPhoto != null && updatedPhoto.isNotEmpty) {
            current['profile_photo'] = updatedPhoto;
            current['company_logo'] = updatedPhoto;
            photoUrl.value = updatedPhoto;
            _photoFile.value = null;
          }
          AppPreferences.saveUserData(current);

          // Keep form fields in sync with what we just saved.
          nameCtrl.text = updatedName;
          emailCtrl.text = updatedEmail;
          addressCtrl.text = updatedAddress;
          displayName.value = updatedName;

          ProfileSync.applyPersonalUpdate(
            name: updatedName,
            email: updatedEmail,
            profilePhoto: updatedPhoto,
            address: updatedAddress,
            cityId: locationPicker.cityId,
            localityId: locationPicker.localityId,
            city: cityMap,
            locality: localityMap,
          );
        } catch (_) {
          // Still navigate back even if local sync fails
        }

        Get.back(result: msg);
        unawaited(
          ProfileSync.refreshEverywhere(showLoading: false).catchError((_) {}),
        );
      } else {
        showError(result.message);
      }
    } catch (e) {
      if (e is ApiException) {
        setSuccess();
        showError(e.message);
      } else {
        handleException(e);
      }
    }
  }
}

// ─── Screen ─────────────────────────────────────────────────────────────────

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final EditProfileController ctrl;

  @override
  void initState() {
    super.initState();
    // Always delete any stale instance so onInit (and _loadFromPrefs) runs fresh.
    Get.delete<EditProfileController>(force: true);
    ctrl = Get.put(EditProfileController());
  }

  @override
  void dispose() {
    Get.delete<EditProfileController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.black,
              size: 20,
            ),
            onPressed: () => AppNavigator.back(),
          ),
          title: Text(
            TKeys.personalInformation.tr,
            style: AppTextStyles.heading4.copyWith(
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Obx(
          () => Stack(
            children: [
              Form(
                key: ctrl.formKey,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 24.h,
                  ),
                  child: _buildFormFields(context),
                ),
              ),
              if (ctrl.isLoadingProfile.value)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.white.withValues(alpha: 0.65),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Obx(
            () => AppButton(
              label: TKeys.updateProfile.tr,
              isLoading: ctrl.isLoading,
              onPressed: ctrl.saveProfile,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Obx(() {
            final file = ctrl.photoFile;
            final url = ctrl.photoUrl.value;
            return Column(
              children: [
                GestureDetector(
                  onTap: () => _showPhotoOptions(context),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 44.r,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage:
                            file != null
                                ? FileImage(file) as ImageProvider
                                : (url != null && url.isNotEmpty)
                                ? NetworkImage(url)
                                : null,
                        child:
                            (file == null && (url == null || url.isEmpty))
                                ? Icon(
                                  Icons.person_rounded,
                                  size: 44.sp,
                                  color: Colors.grey.shade400,
                                )
                                : null,
                      ),
                      CircleAvatar(
                        radius: 13.r,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 13.sp,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  ctrl.displayName.value.isNotEmpty
                      ? ctrl.displayName.value
                      : TKeys.yourName.tr,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 2.h),
                if (ctrl.displayMobile.value.isNotEmpty)
                  Text(
                    '+91 ${ctrl.displayMobile.value}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            );
          }),
        ),
        SizedBox(height: 28.h),
        AppTextField(
          label: TKeys.fullName.tr,
          hint: TKeys.fullNameHint.tr,
          controller: ctrl.nameCtrl,
          textInputAction: TextInputAction.next,
          onChanged: (_) => ctrl.markFormEdited(),
          validator: Validators.fullName,
        ),
        SizedBox(height: 20.h),
        AppTextField(
          label: TKeys.contactNumber.tr,
          hint: '9512345780',
          controller: ctrl.mobileCtrl,
          readOnly: true,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          prefixIcon: Padding(
            padding: EdgeInsetsDirectional.only(start: 14.w, end: 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '+91',
                  style: AppTextStyles.inputText.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  width: 1,
                  height: 20.h,
                  color: AppColors.borderLight,
                ),
                SizedBox(width: 4.w),
              ],
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
        ),
        SizedBox(height: 20.h),
        KeyedSubtree(
          key: ctrl.locationSectionKey,
          child: CityLocalityPickerFields(
            picker: ctrl.locationPicker,
            onError: ctrl.showError,
          ),
        ),
        SizedBox(height: 20.h),
        AppTextField(
          label: TKeys.address.tr,
          hint: TKeys.addressHint.tr,
          controller: ctrl.addressCtrl,
          maxLines: 2,
          textInputAction: TextInputAction.next,
          onChanged: (_) => ctrl.markFormEdited(),
          validator: Validators.address,
        ),
        SizedBox(height: 20.h),
        AppTextField(
          label: TKeys.emailId.tr,
          hint: TKeys.emailHint.tr,
          controller: ctrl.emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onChanged: (_) => ctrl.markFormEdited(),
          validator: Validators.emailRequired,
        ),
      ],
    );
  }

  void _showPhotoOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder:
          (_) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 8.h),
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                SizedBox(height: 12.h),
                ListTile(
                  leading: Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(TKeys.takePhoto.tr),
                  onTap: () {
                    Get.back();
                    ctrl.pickPhoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(TKeys.chooseFromGallery.tr),
                  onTap: () {
                    Get.back();
                    ctrl.pickPhoto(ImageSource.gallery);
                  },
                ),
                SizedBox(height: 8.h),
              ],
            ),
          ),
    );
  }
}
