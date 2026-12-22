import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'profile_setup_controller.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/validators.dart';
import '../auth/screens/employer_auth_page.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/auth_screen_background.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_text_field.dart';
import '../../widgets/city_locality_picker.dart';

class ProfileSetupScreen extends GetView<ProfileSetupController> {
  const ProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        AppNavigator.back();
      },
      child: EmployerAuthPage(
        onBack: () {
          FocusManager.instance.primaryFocus?.unfocus();
          AppNavigator.back();
        },
        child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              EmployerAuthHeading(
                title: TKeys.createProfile.tr,
                subtitle: TKeys.createProfileSubtitle.tr,
                showRoles: false,
              ),
              AuthFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: _buildProfilePhotoSection()),
                    SizedBox(height: 14),
                    AppTextField(
                      label: TKeys.fullName.tr,
                      hint: TKeys.fullNameHint.tr,
                      controller: controller.nameCtrl,
                      validator: Validators.fullName,
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: 12),
                    AppTextField(
                      label: TKeys.mobileNumber.tr,
                      hint: '00000 00000',
                      controller: controller.mobileDisplayCtrl,
                      readOnly: true,
                      keyboardType: TextInputType.phone,
                    ),
                    SizedBox(height: 12),
                    AppTextField(
                      label: TKeys.emailId.tr,
                      hint: TKeys.emailHint.tr,
                      controller: controller.emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.emailRequired,
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: 12),
                    KeyedSubtree(
                      key: controller.locationSectionKey,
                      child: CityLocalityPickerFields(
                        picker: controller.locationPicker,
                        onError: controller.showError,
                      ),
                    ),
                    SizedBox(height: 12),
                    AppTextField(
                      label: TKeys.address.tr,
                      hint: TKeys.addressHint.tr,
                      controller: controller.addressCtrl,
                      maxLines: 2,
                      validator: Validators.address,
                      textInputAction: TextInputAction.done,
                    ),
                    SizedBox(height: 14),
                    Text(
                      TKeys.idDocumentType.tr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryLight,
                      ),
                    ),
                    SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final largeLabels =
                            MediaQuery.textScalerOf(context).scale(14) >= 24;
                        final double width = largeLabels
                            ? constraints.maxWidth
                            : (constraints.maxWidth - 8) / 2;
                        return Obx(
                          () => Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              SizedBox(
                                width: width,
                                child: _buildDocTypeOption(
                                  'pan',
                                  TKeys.panCard.tr,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _buildDocTypeOption(
                                  'aadhaar',
                                  TKeys.aadhaarCard.tr,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 12),
                    Obx(() => _buildDocumentFields()),
                    SizedBox(height: 16),
                    Obx(
                      () => AppButton(
                        label: TKeys.continueText.tr,
                        isLoading: controller.isLoading,

                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          controller.saveProfile();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePhotoSection() {
    return Column(
      children: [
        GestureDetector(
          onTap: controller.pickProfileImage,
          child: Stack(
            children: [
              Obx(
                () => CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.borderLight,
                  backgroundImage: controller.profileImage != null
                      ? FileImage(controller.profileImage!)
                      : null,
                  child: controller.profileImage == null
                      ? Icon(
                          Icons.person_outline_rounded,
                          size: 32,
                          color: AppColors.textHintLight,
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 4),
        Text(
          '${TKeys.uploadPhoto.tr} (${TKeys.optional.tr})',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryLight,
          ),
        ),
        Text(
          TKeys.uploadPhotoHint.tr,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textHintLight,
          ),
        ),
      ],
    );
  }

  Widget _buildDocTypeOption(String type, String label) {
    final isSelected = controller.idDocumentType == type;
    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: () => controller.setDocumentType(type),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.borderLight,
              width: isSelected ? 2 : 1.5,
            ),
            color: isSelected ? AppColors.primaryLight : Colors.white,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: isSelected ? AppColors.primary : AppColors.textHintLight,
                size: 18,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimaryLight,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentFields() {
    if (controller.idDocumentType == 'pan') {
      return _buildDocumentUpload(
        label: TKeys.panCard.tr,
        file: controller.panDocument,
        onUpload: controller.pickPanDocument,
      );
    }
    return Column(
      children: [
        _buildDocumentUpload(
          label: TKeys.aadhaarFront.tr,
          file: controller.aadhaarFront,
          onUpload: controller.pickAadhaarFront,
        ),
        SizedBox(height: 12),
        _buildDocumentUpload(
          label: TKeys.aadhaarBack.tr,
          file: controller.aadhaarBack,
          onUpload: controller.pickAadhaarBack,
        ),
      ],
    );
  }

  /// Upload block with blue Upload button (label follows selected ID type).
  Widget _buildDocumentUpload({
    required String label,
    required File? file,
    required VoidCallback onUpload,
  }) {
    final hasFile = file != null;
    final isPdf = ProfileSetupController.isPdfFile(file);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                hasFile && isPdf
                    ? Icons.picture_as_pdf_outlined
                    : Icons.badge_outlined,
                size: 22,
                color: AppColors.textSecondaryLight,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasFile
                      ? ProfileSetupController.fileDisplayName(file)
                      : label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: hasFile
                        ? AppColors.success
                        : AppColors.textPrimaryLight,
                  ),
                ),
              ),
              if (hasFile)
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
            ],
          ),
          SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onUpload,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(AppSizes.touchTarget),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                TKeys.upload.tr,
                style: AppTextStyles.button.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
