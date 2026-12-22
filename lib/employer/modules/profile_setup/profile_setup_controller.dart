import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../network/api_exception.dart';
import '../../repositories/app_settings_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/image_pick_crop.dart';
import '../../utils/form_focus_helper.dart';
import '../../utils/profile_sync.dart';
import '../../utils/registration_access.dart';
import '../../utils/user_friendly_message.dart';
import '../../widgets/city_locality_picker.dart';

class ProfileSetupController extends BaseController {
  static ProfileSetupController get to => Get.find();

  final _repo = AuthRepository();
  final _profileRepo = ProfileRepository();
  final _picker = ImagePicker();
  final locationPicker = CityLocalityPickerController();

  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final mobileDisplayCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final locationSectionKey = GlobalKey();

  final _profileImage = Rxn<File>();
  final _panDocument = Rxn<File>();
  final _aadhaarFront = Rxn<File>();
  final _aadhaarBack = Rxn<File>();
  final _idDocumentType = 'pan'.obs; // 'pan' or 'aadhaar'
  final _mobile = ''.obs;

  File? get profileImage => _profileImage.value;
  File? get panDocument => _panDocument.value;
  File? get aadhaarFront => _aadhaarFront.value;
  File? get aadhaarBack => _aadhaarBack.value;
  String get idDocumentType => _idDocumentType.value;
  String get mobile => _mobile.value;

  void setDocumentType(String type) {
    if (_idDocumentType.value == type) return;
    _idDocumentType.value = type;
    // Switching type clears the other side so UI doesn't keep a failed file.
    if (type == 'pan') {
      _aadhaarFront.value = null;
      _aadhaarBack.value = null;
    } else {
      _panDocument.value = null;
    }
  }

  static String fileDisplayName(File? file) {
    if (file == null) return '';
    return file.path.split(RegExp(r'[\\/]')).last;
  }

  static bool isPdfFile(File? file) {
    if (file == null) return false;
    return file.path.toLowerCase().endsWith('.pdf');
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    final fromArgs = (args['mobile'] as String? ?? '').trim();
    final user = AppPreferences.getUserData();
    final fromUser = (user?['mobile'] ?? user?['phone'] ?? '').toString().trim();
    _mobile.value = fromArgs.isNotEmpty ? fromArgs : fromUser;
    mobileDisplayCtrl.text =
        _mobile.value.isEmpty ? '+91' : '+91 ${_mobile.value}';
    locationPicker.ensureCitiesLoaded();
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    addressCtrl.dispose();
    mobileDisplayCtrl.dispose();
    super.onClose();
  }

  Future<void> pickProfileImage() async {
    final file = await ImagePickCrop.pickAndCrop(
      source: ImageSource.gallery,
      title: TKeys.cropProfilePhoto.tr,
    );
    if (file != null) _profileImage.value = file;
  }

  Future<void> pickPanDocument() => _pickImageOrPdf(_panDocument);

  Future<void> pickAadhaarFront() => _pickImageOrPdf(_aadhaarFront);

  Future<void> pickAadhaarBack() => _pickImageOrPdf(_aadhaarBack);

  Future<void> _pickImageOrPdf(Rxn<File> target) async {
    final choice = await Get.bottomSheet<String>(
      SafeArea(
        child: Container(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                TKeys.upload.tr,
                style: AppTextStyles.heading4,
              ),
              SizedBox(height: 8.h),
              ListTile(
                leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: Text(TKeys.chooseFromGallery.tr, style: AppTextStyles.bodyMedium),
                onTap: () => Get.back(result: 'image'),
              ),
              ListTile(
                leading: Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
                title: Text(TKeys.uploadPdf.tr, style: AppTextStyles.bodyMedium),
                onTap: () => Get.back(result: 'pdf'),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );

    if (choice == 'image') {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (image != null) target.value = File(image.path);
    } else if (choice == 'pdf') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      final path = result?.files.single.path;
      if (path != null && path.isNotEmpty) {
        target.value = File(path);
      }
    }
  }

  Future<void> saveProfile() async {
    if (!FormFocusHelper.validateAndFocus(formKey)) return;
    if (!locationPicker.validateAll()) {
      FormFocusHelper.scrollTo(locationSectionKey.currentContext);
      return;
    }

    if (_idDocumentType.value == 'pan' && _panDocument.value == null) {
      showError(TKeys.panDocumentRequired.tr);
      return;
    }

    if (_idDocumentType.value == 'aadhaar' &&
        (_aadhaarFront.value == null || _aadhaarBack.value == null)) {
      showError(TKeys.aadhaarBothRequired.tr);
      return;
    }

    setLoading();
    try {
      // Read admin toggle BEFORE submit (ON = pending/login, OFF = home).
      final flags =
          await AppSettingsRepository.instance.getRegistrationFlags();

      final result = await _repo.registerProfile(
        mobile: _mobile.value,
        fullName: nameCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        address: addressCtrl.text.trim(),
        cityId: locationPicker.cityId!.toString(),
        localityId: locationPicker.localityId!.toString(),
        localityType: locationPicker.localityType,
        idDocumentType: _idDocumentType.value,
        profilePhoto: _profileImage.value,
        panDocument:
            _idDocumentType.value == 'pan' ? _panDocument.value : null,
        aadhaarFront:
            _idDocumentType.value == 'aadhaar' ? _aadhaarFront.value : null,
        aadhaarBack:
            _idDocumentType.value == 'aadhaar' ? _aadhaarBack.value : null,
      );

      if (result.success && result.data != null) {
        final data = Map<String, dynamic>.from(result.data!);
        final apiMessage = result.message.trim();
        final token = (data['token'] ?? '').toString().trim();
        final employer = data['employer'] as Map<String, dynamic>?;

        final nav = RegistrationAccess.decideAfterRegister(
          data,
          requireApproval: flags.requireApproval,
          autoApprove: flags.autoApprove,
          settingsLoaded: flags.loaded,
          message: apiMessage,
        );

        // ignore: avoid_print
        print(
          '[RegisterNav] settings(require=${flags.requireApproval}, '
          'auto=${flags.autoApprove}, loaded=${flags.loaded}) '
          'pending=${data['pending_admin_approval']} '
          'can_login=${data['can_login']} '
          'status=${data['verification_status']} '
          'hasToken=${token.isNotEmpty} → $nav',
        );

        setSuccess();

        // Always stash city/tehsil — register API often returns locality_id:null.
        final pendingLocation = <String, dynamic>{
          'mobile': _mobile.value,
          'city_id': locationPicker.cityId,
          'locality_id': locationPicker.localityId,
          'locality_type': locationPicker.localityType ?? 'tehsil',
          if (locationPicker.selectedCity.value != null)
            'city': Map<String, dynamic>.from(
              locationPicker.selectedCity.value!,
            ),
          if (locationPicker.selectedLocality.value != null)
            'locality': Map<String, dynamic>.from(
              locationPicker.selectedLocality.value!,
            ),
          'name': nameCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'address': addressCtrl.text.trim(),
        };
        AppPreferences.savePendingRegisterLocation(pendingLocation);

        switch (nav) {
          case RegistrationNav.pending:
            AppPreferences.removeToken();
            AppPreferences.removeUserData();
            AppPreferences.setLoggedIn(false);
            AppPreferences.setProfileComplete(false);
            showInfo(
              apiMessage.isNotEmpty
                  ? apiMessage
                  : TKeys.pendingAdminApproval.tr,
            );
            Get.offAllNamed(AppRoutes.login);
            return;

          case RegistrationNav.home:
            if (token.isEmpty) {
              // Safety: never open Home without Bearer token.
              showInfo(
                apiMessage.isNotEmpty
                    ? apiMessage
                    : TKeys.pendingAdminApproval.tr,
              );
              Get.offAllNamed(AppRoutes.login);
              return;
            }
            AppPreferences.saveToken(token);
            AppPreferences.setLoggedIn(true);
            AppPreferences.setProfileComplete(true);
            final city = locationPicker.selectedCity.value;
            final locality = locationPicker.selectedLocality.value;
            final localityType = locationPicker.localityType;
            final filled = <String, dynamic>{
              'name': nameCtrl.text.trim(),
              'full_name': nameCtrl.text.trim(),
              'display_name': nameCtrl.text.trim(),
              'email': emailCtrl.text.trim(),
              'address': addressCtrl.text.trim(),
              'mobile': _mobile.value,
              'city_id': locationPicker.cityId,
              'locality_id': locationPicker.localityId,
              if (localityType != null) 'locality_type': localityType,
              // Aliases so profile autofill works if API uses tehsil keys.
              if (locationPicker.localityId != null)
                'tehsil_id': locationPicker.localityId,
              if (city != null) 'city': Map<String, dynamic>.from(city),
              if (locality != null) ...{
                'locality': Map<String, dynamic>.from(locality),
                'tehsil': Map<String, dynamic>.from(locality),
              },
            };
            final saved = ProfileSync.normalizeLocationFields({
              ...?employer,
              ...filled,
              // Prefer API photo/ids when present; keep form location names.
              if (employer?['profile_photo'] != null)
                'profile_photo': employer!['profile_photo'],
              if (employer?['id'] != null) 'id': employer!['id'],
            });
            AppPreferences.saveUserData(saved);
            final uid = (employer?['id'] ?? saved['id'])?.toString();
            if (uid != null && uid.isNotEmpty) {
              AppPreferences.saveUserId(uid);
            }

            // Register endpoint saves city but often drops tehsil — sync via
            // the personal-update API that does persist locality.
            await _syncLocationAfterRegister(
              name: nameCtrl.text.trim(),
              email: emailCtrl.text.trim(),
              mobile: _mobile.value,
              address: addressCtrl.text.trim(),
            );

            showSuccess(
              apiMessage.isNotEmpty
                  ? apiMessage
                  : TKeys.registerSubmittedSuccessfully.tr,
            );
            Get.offAllNamed(AppRoutes.main);
            return;

          case RegistrationNav.messageOnly:
            AppPreferences.removeToken();
            AppPreferences.setLoggedIn(false);
            AppPreferences.setProfileComplete(false);
            showInfo(
              apiMessage.isNotEmpty
                  ? apiMessage
                  : TKeys.registrationFailed.tr,
            );
            Get.offAllNamed(AppRoutes.login);
            return;
        }
      } else {
        setSuccess();
        final msg = result.message.isNotEmpty
            ? result.message
            : TKeys.registrationFailed.tr;
        _handleDocumentUploadFailure(msg);
        showError(msg);
      }
    } catch (e) {
      setSuccess();
      if (e is ApiException) {
        final msg = e.message.trim().isNotEmpty
            ? UserFriendlyMessage.fromException(e)
            : TKeys.registrationFailed.tr;
        _handleDocumentUploadFailure(msg, errors: e.data?['errors']);
        showError(msg);
      } else {
        handleException(e);
      }
    }
  }

  /// Clears failed PAN / Aadhaar picks so user can upload again.
  void _handleDocumentUploadFailure(
    String message, {
    dynamic errors,
  }) {
    final lower = message.toLowerCase();
    var clearPan = lower.contains('pan');
    var clearAadhaar = lower.contains('aadhaar') || lower.contains('aadhar');
    var clearPhoto = lower.contains('profile_photo') ||
        lower.contains('profile photo') ||
        (lower.contains('photo') && lower.contains('failed'));

    if (errors is Map) {
      for (final key in errors.keys) {
        final k = key.toString().toLowerCase();
        if (k.contains('pan')) clearPan = true;
        if (k.contains('aadhaar') || k.contains('aadhar')) clearAadhaar = true;
        if (k.contains('profile_photo') || k.contains('photo')) {
          clearPhoto = true;
        }
      }
    }

    // Generic "document / upload failed" → clear current ID doc selection.
    if (!clearPan &&
        !clearAadhaar &&
        (lower.contains('failed to upload') ||
            lower.contains('upload failed') ||
            lower.contains('document'))) {
      if (_idDocumentType.value == 'pan') {
        clearPan = true;
      } else {
        clearAadhaar = true;
      }
    }

    if (clearPan) _panDocument.value = null;
    if (clearAadhaar) {
      _aadhaarFront.value = null;
      _aadhaarBack.value = null;
    }
    if (clearPhoto) _profileImage.value = null;
  }

  /// Register API keeps city but often stores locality_id as null. Personal
  /// update endpoint does persist tehsil — call it once after register.
  Future<void> _syncLocationAfterRegister({
    required String name,
    required String email,
    required String mobile,
    required String address,
  }) async {
    final cityId = locationPicker.cityId;
    final localityId = locationPicker.localityId;
    if (cityId == null || localityId == null) return;
    try {
      await _profileRepo.updatePersonalInfo(
        name: name,
        email: email,
        mobile: mobile,
        address: address,
        cityId: cityId,
        localityId: localityId,
        localityType: locationPicker.localityType ?? 'tehsil',
      );
      AppPreferences.clearPendingRegisterLocation();
    } catch (_) {
      // Keep pending location for login-time retry.
    }
  }
}
