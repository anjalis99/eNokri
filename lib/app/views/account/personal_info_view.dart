import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/personal_info_controller.dart';
import '../../data/location_models.dart';
import '../../themes/app_colors.dart';
import '../../services/profile_completion_flow.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/education_type_change_section.dart';
import '../../widgets/gender_selector.dart';
import '../../widgets/searchable_picker_sheet.dart';

class PersonalInfoView extends GetView<PersonalInfoController> {
  const PersonalInfoView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.textDark,
              size: 28,
            ),
            onPressed: ProfileCompletionFlow.handleBack,
          ),
          title: Text(
            'personal_info_title'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                'personal_info_subtitle'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Avatar with camera
              KeyedSubtree(
                key: controller.photoFieldKey,
                child: Column(
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: () => _showImageOptions(controller),
                        child: Obx(
                          () => Stack(
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFE8EFF8),
                                  border: Border.all(
                                    color: controller.photoError.value.isNotEmpty
                                        ? Colors.red
                                        : AppColors.border,
                                    width: 2,
                                  ),
                                ),
                                child: ClipOval(
                                  child: controller.imagePath.value.isNotEmpty
                                      ? Image.file(
                                          File(controller.imagePath.value),
                                          fit: BoxFit.cover,
                                        )
                                      : controller.profilePhotoUrl.value.isNotEmpty
                                      ? Image.network(
                                          controller.profilePhotoUrl.value,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                            Icons.person,
                                            color: AppColors.textGray,
                                            size: 52,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          color: AppColors.textGray,
                                          size: 52,
                                        ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Obx(
                      () => controller.photoError.value.isEmpty
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                controller.photoError.value,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  controller.fullNameController.text.isNotEmpty
                      ? controller.fullNameController.text
                      : 'User',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Center(
                child: Text(
                  controller.mobileController.text.isNotEmpty
                      ? '+91 ${controller.mobileController.text}'
                      : '',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textGray,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Full Name
              KeyedSubtree(
                key: controller.fullNameFieldKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'full_name'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textLabel,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Obx(
                      () => AppTextField(
                        hint: 'enter_full_name'.tr,
                        controller: controller.fullNameController,
                        focusNode: controller.fullNameFocus,
                        errorText: controller.fullNameError.value.isEmpty
                            ? null
                            : controller.fullNameError.value,
                        onChanged: (_) => controller.fullNameError.value = '',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Mobile Number (read-only)
              Text(
                'mobile_number'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textLabel,
                ),
              ),
              const SizedBox(height: 6),
              AppTextField(
                hint: '9512345780',
                controller: controller.mobileController,
                readOnly: true,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                prefix: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Text(
                    '+91',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Date of Birth
              KeyedSubtree(
                key: controller.dobFieldKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'date_of_birth'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textLabel,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Obx(
                      () => AppTextField(
                        hint: 'dd_mm_yyyy'.tr,
                        controller: controller.dobController,
                        readOnly: true,
                        errorText: controller.dobError.value.isEmpty
                            ? null
                            : controller.dobError.value,
                        onTap: () {
                          controller.dobError.value = '';
                          controller.pickDob(context);
                        },
                        suffix: const Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Gender
              Text(
                'gender'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textLabel,
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => GenderSelector(
                  selected: controller.selectedGender.value,
                  onChanged: (g) => controller.selectedGender.value = g,
                ),
              ),
              const SizedBox(height: 16),

              // User Type (+ education type change prompt from API)
              Obx(() {
                final type = controller.userType.value.toLowerCase();
                final change = controller.educationTypeChange.value;
                if (type.isEmpty && change == null) {
                  return const SizedBox.shrink();
                }
                return EducationTypeChangeSection(
                  change: change,
                  currentUserType: type,
                  isSwitching: controller.isSwitchingUserType.value,
                  onSwitchRequested: controller.switchUserType,
                );
              }),

              // Address
              KeyedSubtree(
                key: controller.addressFieldKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'address'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textLabel,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Obx(
                      () => AppTextField(
                        hint: 'enter_address'.tr,
                        controller: controller.addressController,
                        focusNode: controller.addressFocus,
                        errorText: controller.addressError.value.isEmpty
                            ? null
                            : controller.addressError.value,
                        onChanged: (_) => controller.addressError.value = '',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // City + Locality
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: KeyedSubtree(
                      key: controller.cityFieldKey,
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'city'.tr,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textLabel,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Obx(() {
                          final city = controller.selectedCity.value;
                          final hasError =
                              controller.cityError.value.isNotEmpty;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () async {
                                  if (controller.isLoadingCities.value) return;
                                  final picked =
                                      await showSearchablePickerSheet<CityItem>(
                                    context: context,
                                    title: 'select_city'.tr,
                                    items: List<CityItem>.from(
                                        controller.cityList),
                                    labelOf: (c) => c.name,
                                    isLoading: controller.isLoadingCities.value,
                                    searchHint: 'search_city_hint'.tr,
                                    emptyText: 'no_city_found'.tr,
                                    onSearch: controller.searchCities,
                                  );
                                  if (picked != null) {
                                    controller.onCitySelected(picked);
                                    controller.cityError.value = '';
                                    controller.localityError.value = '';
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: AppColors.inputBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: hasError
                                          ? Colors.red.shade300
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          city?.name ?? 'select'.tr,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: city != null
                                                ? AppColors.textDark
                                                : AppColors.textGray,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      controller.isLoadingCities.value
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2))
                                          : const Icon(
                                              Icons.keyboard_arrow_down,
                                              size: 18,
                                              color: AppColors.textGray),
                                    ],
                                  ),
                                ),
                              ),
                              if (hasError)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    controller.cityError.value,
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.red),
                                  ),
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: KeyedSubtree(
                      key: controller.localityFieldKey,
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'locality'.tr,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textLabel,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Obx(() {
                          final locality = controller.selectedLocality.value;
                          final hasCity = controller.selectedCity.value != null;
                          final hasError =
                              controller.localityError.value.isNotEmpty;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: hasCity
                                    ? () async {
                                        if (controller
                                            .isLoadingLocalities.value) {
                                          return;
                                        }
                                        await controller
                                            .prepareLocalitiesForPicker();
                                        if (!context.mounted) return;
                                        final picked =
                                            await showSearchablePickerSheet<
                                                LocalityItem>(
                                          context: context,
                                          title: 'select_locality'.tr,
                                          items: List<LocalityItem>.from(
                                            controller.localityList,
                                          ),
                                          labelOf: (l) => l.label,
                                          isLoading: controller
                                              .isLoadingLocalities.value,
                                          searchHint: 'search_locality_hint'.tr,
                                          emptyText: 'no_locality_found'.tr,
                                          onSearch: controller.searchLocalities,
                                        );
                                        if (picked != null) {
                                          controller.selectedLocality.value =
                                              picked;
                                          controller.localityError.value = '';
                                        }
                                      }
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: hasCity
                                        ? AppColors.inputBg
                                        : AppColors.inputBg.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: hasError
                                          ? Colors.red.shade300
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          locality?.label ??
                                              (hasCity
                                                  ? 'select'.tr
                                                  : 'select_city_first'.tr),
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: locality != null
                                                ? AppColors.textDark
                                                : AppColors.textGray,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      controller.isLoadingLocalities.value
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2))
                                          : const Icon(
                                              Icons.keyboard_arrow_down,
                                              size: 18,
                                              color: AppColors.textGray),
                                    ],
                                  ),
                                ),
                              ),
                              if (hasError)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    controller.localityError.value,
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.red),
                                  ),
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Obx(() {
                final msg = controller.errorMessage.value;
                if (msg.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    msg,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                );
              }),
              Obx(
                () => AppButton(
                  text: 'save_changes'.tr,
                  isLoading: controller.isLoading.value,
                  onPressed: controller.saveChanges,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

void _showImageOptions(PersonalInfoController controller) {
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
            'profile_photo'.tr,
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
              _ImageSourceOption(
                icon: Icons.camera_alt_rounded,
                label: 'camera'.tr,
                onTap: () => controller.pickImage(ImageSource.camera),
              ),
              _ImageSourceOption(
                icon: Icons.photo_library_rounded,
                label: 'gallery'.tr,
                onTap: () => controller.pickImage(ImageSource.gallery),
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

class _ImageSourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ImageSourceOption({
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
