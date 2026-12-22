import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'profile_setup_controller.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/validators.dart';
import '../../widgets/app_logo_widget.dart';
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
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: AuthScreenBackground(
          showBackgroundImage: false,
          showBottomWave: true,
          backgroundOpacity: 0,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
                  child: Form(
                    key: controller.formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Compact top bar: back + small logo
                        Row(
                          children: [
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 20,
                              ),
                              onPressed: () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                AppNavigator.back();
                              },
                            ),
                            const Expanded(
                              child: AppLogoSmall(width: 130, centered: true),
                            ),
                            SizedBox(width: 40.w), // balance back button
                          ],
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          TKeys.createProfile.tr,
                          style: AppTextStyles.heading2.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 22.sp,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          TKeys.createProfileSubtitle.tr,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 12.h),
                        AuthFormCard(
                          padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(child: _buildProfilePhotoSection()),
                              SizedBox(height: 14.h),
                              AppTextField(
                                label: TKeys.fullName.tr,
                                hint: TKeys.fullNameHint.tr,
                                controller: controller.nameCtrl,
                                validator: Validators.fullName,
                                textInputAction: TextInputAction.next,
                              ),
                              SizedBox(height: 12.h),
                              AppTextField(
                                label: TKeys.mobileNumber.tr,
                                hint: '00000 00000',
                                controller: controller.mobileDisplayCtrl,
                                readOnly: true,
                                keyboardType: TextInputType.phone,
                                prefixIcon: const IndiaMobilePrefix(),
                                prefixIconConstraints: const BoxConstraints(
                                  minWidth: 0,
                                  minHeight: 0,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              AppTextField(
                                label: TKeys.emailId.tr,
                                hint: TKeys.emailHint.tr,
                                controller: controller.emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                validator: Validators.emailRequired,
                                textInputAction: TextInputAction.next,
                              ),
                              SizedBox(height: 12.h),
                              KeyedSubtree(
                                key: controller.locationSectionKey,
                                child: CityLocalityPickerFields(
                                  picker: controller.locationPicker,
                                  onError: controller.showError,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              AppTextField(
                                label: TKeys.address.tr,
                                hint: TKeys.addressHint.tr,
                                controller: controller.addressCtrl,
                                maxLines: 2,
                                validator: Validators.address,
                                textInputAction: TextInputAction.done,
                              ),
                              SizedBox(height: 14.h),
                              Text(
                                TKeys.idDocumentType.tr,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimaryLight,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Obx(
                                () => Row(
                                  children: [
                                    _buildDocTypeOption(
                                      'pan',
                                      TKeys.panCard.tr,
                                    ),
                                    SizedBox(width: 12.w),
                                    _buildDocTypeOption(
                                      'aadhaar',
                                      TKeys.aadhaarCard.tr,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 12.h),
                              Obx(() => _buildDocumentFields()),
                              SizedBox(height: 16.h),
                              Obx(
                                () => AppButton(
                                  label: TKeys.continueText.tr,
                                  isLoading: controller.isLoading,
                                  borderRadius: 10,
                                  onPressed: () {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    controller.saveProfile();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 12.h),
                      ],
                    ),
                  ),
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
                  radius: 34.r,
                  backgroundColor: AppColors.borderLight,
                  backgroundImage: controller.profileImage != null
                      ? FileImage(controller.profileImage!)
                      : null,
                  child: controller.profileImage == null
                      ? Icon(
                          Icons.person_outline_rounded,
                          size: 32.sp,
                          color: AppColors.textHintLight,
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 24.w,
                  height: 24.w,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: 13.sp,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          '${TKeys.uploadPhoto.tr} (${TKeys.optional.tr})',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryLight,
            fontSize: 11.sp,
          ),
        ),
        Text(
          TKeys.uploadPhotoHint.tr,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textHintLight,
            fontSize: 10.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildDocTypeOption(String type, String label) {
    final isSelected = controller.idDocumentType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.setDocumentType(type),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 14.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10.r),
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
                size: 18.sp,
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimaryLight,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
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
      return _buildFigmaUploadBlock(
        label: TKeys.panCard.tr,
        file: controller.panDocument,
        onUpload: controller.pickPanDocument,
      );
    }
    return Column(
      children: [
        _buildFigmaUploadBlock(
          label: TKeys.aadhaarFront.tr,
          file: controller.aadhaarFront,
          onUpload: controller.pickAadhaarFront,
        ),
        SizedBox(height: 12.h),
        _buildFigmaUploadBlock(
          label: TKeys.aadhaarBack.tr,
          file: controller.aadhaarBack,
          onUpload: controller.pickAadhaarBack,
        ),
      ],
    );
  }

  /// Upload block with blue Upload button (label follows selected ID type).
  Widget _buildFigmaUploadBlock({
    required String label,
    required File? file,
    required VoidCallback onUpload,
  }) {
    final hasFile = file != null;
    final isPdf = ProfileSetupController.isPdfFile(file);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                hasFile && isPdf
                    ? Icons.picture_as_pdf_outlined
                    : Icons.badge_outlined,
                size: 22.sp,
                color: AppColors.textSecondaryLight,
              ),
              SizedBox(width: 10.w),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasFile)
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20.sp,
                ),
            ],
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton(
              onPressed: onUpload,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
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
