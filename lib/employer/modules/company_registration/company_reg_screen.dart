import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'company_reg_controller.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/validators.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_text_field.dart';
import '../../widgets/employer_form_layout.dart';

class CompanyRegScreen extends GetView<CompanyRegController> {
  const CompanyRegScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        AppNavigator.back();
      },
      child: Scaffold(
        appBar: employerFormAppBar(
          context,
          TKeys.companyRegTitle.tr,
          const AppBackButton(),
        ),
        body: SafeArea(
          child: Form(
            key: controller.formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: EmployerFormScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TKeys.companyRegSubtitle.tr,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondaryLight,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  _SectionHeader(title: TKeys.basicInformation.tr),
                  SizedBox(height: 16.h),
                  // Company Name
                  AppTextField(
                    label: TKeys.companyName.tr,
                    hint: TKeys.companyNameHint.tr,
                    controller: controller.companyNameCtrl,
                    validator: Validators.companyName,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
                    child: Text(
                      TKeys.fieldHelperCompanyName.tr,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  // Business Type
                  AppTextField(
                    label: TKeys.businessType.tr,
                    hint: TKeys.businessTypeHint.tr,
                    controller: controller.businessTypeCtrl,
                    validator: Validators.businessType,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  // Industry Category
                  AppTextField(
                    label: TKeys.industryCategory.tr,
                    hint: TKeys.industryCategoryHint.tr,
                    controller: controller.industryCategoryCtrl,
                    validator: Validators.industryCategory,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  // Company Size
                  AppTextField(
                    label: TKeys.companySize.tr,
                    hint: TKeys.companySizeHint.tr,
                    controller: controller.companySizeCtrl,
                    keyboardType: TextInputType.number,
                    validator: Validators.companySize,
                    maxLength: 50,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                    ],
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  // Company Address
                  AppTextField(
                    label: TKeys.companyAddress.tr,
                    hint: TKeys.companyAddressHint.tr,
                    controller: controller.companyAddressCtrl,
                    maxLines: 2,
                    maxLength: 250,
                    validator: Validators.companyAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
                    child: Text(
                      TKeys.fieldHelperCompanyLocation.tr,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  // Website
                  AppTextField(
                    label: '${TKeys.companyWebsite.tr} (${TKeys.optional.tr})',
                    hint: TKeys.companyWebsiteHint.tr,
                    controller: controller.websiteCtrl,
                    keyboardType: TextInputType.url,
                    maxLength: 200,
                    validator: Validators.url,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  // Description (optional)
                  AppTextField(
                    label:
                        '${TKeys.companyDescription.tr} (${TKeys.optional.tr})',
                    hint:
                        '${TKeys.companyDescriptionHint.tr} (${TKeys.optional.tr})',
                    controller: controller.descriptionCtrl,
                    maxLines: 4,
                    maxLength: 500,
                    showCounter: true,
                    validator: Validators.companyDescription,
                    textInputAction: TextInputAction.next,
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
                    child: Text(
                      TKeys.fieldHelperCompanyDetails.tr,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  _SectionHeader(title: TKeys.hrDetails.tr),
                  SizedBox(height: 16.h),
                  AppTextField(
                    label: TKeys.hrName.tr,
                    hint: TKeys.hrNameHint.tr,
                    controller: controller.hrNameCtrl,
                    validator: Validators.hrName,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  AppTextField(
                    label: TKeys.hrEmail.tr,
                    hint: TKeys.hrEmailHint.tr,
                    controller: controller.hrEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.hrEmail,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  AppTextField(
                    label: TKeys.hrPhoneNumber.tr,
                    hint: '00000 00000',
                    controller: controller.hrPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    prefixText: '+91 ',
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: Validators.mobile,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 24.h),
                  _SectionHeader(title: TKeys.verificationDocuments.tr),
                  SizedBox(height: 16.h),
                  // GST Number
                  AppTextField(
                    label: TKeys.gstOptional.tr,
                    hint: TKeys.gstHint.tr,
                    controller: controller.gstCtrl,
                    validator: Validators.gst,
                    textInputAction: TextInputAction.next,
                  ),
                  SizedBox(height: 16.h),
                  // Document uploads
                  _buildFileUploadTile(
                    label: TKeys.aadharPanCard.tr,
                    icon: Icons.badge_outlined,
                    onTap: controller.pickDocument,
                    fileRx: controller.docFileRx,
                  ),
                  SizedBox(height: 12.h),
                  _buildFileUploadTile(
                    label: '${TKeys.companyLogo.tr} (${TKeys.optional.tr})',
                    icon: Icons.image_outlined,
                    onTap: controller.pickLogo,
                    fileRx: controller.logoFileRx,
                  ),
                  SizedBox(height: 12.h),
                  _buildFileUploadTile(
                    label: TKeys.companyPhoto.tr,
                    icon: Icons.business_outlined,
                    onTap: controller.pickPhoto,
                    fileRx: controller.photoFileRx,
                  ),
                  SizedBox(height: 32.h),
                  Obx(
                    () => AppButton(
                      label: TKeys.submit.tr,
                      isLoading: controller.isLoading,
                      onPressed: controller.submitCompanyRegistration,
                    ),
                  ),
                  SizedBox(height: 24.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileUploadTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required Rxn<File> fileRx,
  }) {
    return Obx(() {
      final hasFile = fileRx.value != null;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: hasFile ? AppColors.primary : AppColors.borderLight,
            ),
            color: hasFile ? AppColors.primaryLight : AppColors.surfaceLight,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22.sp,
                color: hasFile ? AppColors.primary : AppColors.textHintLight,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: hasFile
                        ? AppColors.primary
                        : AppColors.textPrimaryLight,
                    fontWeight: hasFile ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Icon(
                hasFile
                    ? Icons.check_circle_rounded
                    : Icons.upload_file_rounded,
                size: 22.sp,
                color: hasFile ? AppColors.success : AppColors.textHintLight,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: AppTextStyles.heading3.copyWith(color: AppColors.secondary),
      ),
    );
  }
}
