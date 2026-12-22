import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:image_picker/image_picker.dart';
import '../../core/base_controller.dart';
import '../../constants/api_constants.dart';
import '../../network/api_client.dart';
import '../../repositories/profile_repository.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../localization/translation_keys.dart';
import '../../utils/image_pick_crop.dart';
import '../../utils/form_focus_helper.dart';

class CompanyRegController extends BaseController {
  static CompanyRegController get to => Get.find();

  final _repo = ProfileRepository();
  final _picker = ImagePicker();

  // Form controllers
  final companyNameCtrl = TextEditingController();
  final businessTypeCtrl = TextEditingController();
  final companyAddressCtrl = TextEditingController();
  final websiteCtrl = TextEditingController();
  final hrNameCtrl = TextEditingController();
  final hrEmailCtrl = TextEditingController();
  final hrPhoneCtrl = TextEditingController();
  final gstCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final companySizeCtrl = TextEditingController();
  final industryCategoryCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // Files
  final _logoFile = Rxn<File>();
  final _photoFile = Rxn<File>();
  final _docFile = Rxn<File>();

  // Step tracking (1 = basic info, 2 = hr details, 3 = documents)
  final _currentStep = 0.obs;

  File? get logoFile => _logoFile.value;
  File? get photoFile => _photoFile.value;
  File? get docFile => _docFile.value;

  Rxn<File> get logoFileRx => _logoFile;
  Rxn<File> get photoFileRx => _photoFile;
  Rxn<File> get docFileRx => _docFile;
  int get currentStep => _currentStep.value;

  @override
  void onClose() {
    companyNameCtrl.dispose();
    businessTypeCtrl.dispose();
    companyAddressCtrl.dispose();
    websiteCtrl.dispose();
    hrNameCtrl.dispose();
    hrEmailCtrl.dispose();
    hrPhoneCtrl.dispose();
    gstCtrl.dispose();
    descriptionCtrl.dispose();
    companySizeCtrl.dispose();
    industryCategoryCtrl.dispose();
    super.onClose();
  }

  Future<void> pickLogo() async {
    final file = await ImagePickCrop.pickAndCrop(
      source: ImageSource.gallery,
      title: TKeys.cropCompanyLogo.tr,
      circle: false,
    );
    if (file != null) _logoFile.value = file;
  }

  Future<void> pickPhoto() async {
    final file = await ImagePickCrop.pickAndCrop(
      source: ImageSource.gallery,
      title: TKeys.cropCompanyPhoto.tr,
      circle: false,
    );
    if (file != null) _photoFile.value = file;
  }

  Future<void> pickDocument() async {
    final img = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 90);
    if (img != null) _docFile.value = File(img.path);
  }

  Future<void> submitCompanyRegistration() async {
    if (!FormFocusHelper.validateAndFocus(formKey)) return;

    setLoading();
    try {
      // Upload logo if provided
      if (_logoFile.value != null) {
        final fd = FormData.fromMap({
          'logo': await MultipartFile.fromFile(_logoFile.value!.path,
              filename: 'logo.jpg'),
        });
        await ApiClient.instance.upload(ApiConstants.uploadCompanyLogo,
            formData: fd);
      }

      // Upload company photo if provided
      if (_photoFile.value != null) {
        final fd = FormData.fromMap({
          'photo': await MultipartFile.fromFile(_photoFile.value!.path,
              filename: 'company_photo.jpg'),
        });
        await ApiClient.instance
            .upload(ApiConstants.uploadCompanyPhoto, formData: fd);
      }

      // Upload KYC document
      if (_docFile.value != null) {
        final fd = FormData.fromMap({
          'document': await MultipartFile.fromFile(_docFile.value!.path,
              filename: 'kyc_doc.jpg'),
        });
        await ApiClient.instance
            .upload(ApiConstants.uploadDocument, formData: fd);
      }

      final data = {
        'name': companyNameCtrl.text.trim(),
        'business_type': businessTypeCtrl.text.trim(),
        'address': companyAddressCtrl.text.trim(),
        'website': websiteCtrl.text.trim(),
        'hr_name': hrNameCtrl.text.trim(),
        'hr_email': hrEmailCtrl.text.trim(),
        'hr_phone': hrPhoneCtrl.text.trim(),
        'gst_number': gstCtrl.text.trim(),
        'description': descriptionCtrl.text.trim(),
        'company_size': companySizeCtrl.text.trim(),
        'industry_category': industryCategoryCtrl.text.trim(),
      };

      final result = await _repo.registerCompany(data);
      setSuccess();

      if (result.success) {
        if (result.data != null) {
          AppPreferences.saveCompanyData(result.data!.toJson());
        }
        Get.offAllNamed(AppRoutes.verificationPending);
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }
}
