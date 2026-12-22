import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/create_profile_controller.dart';
import '../../data/location_models.dart';
import '../../services/app_settings_service.dart';
import '../../themes/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/gender_selector.dart';
import '../../widgets/searchable_picker_sheet.dart';

class CreateProfileView extends GetView<CreateProfileController> {
  const CreateProfileView({super.key});

  String _userTypeLabel(String type) {
    if (type == 'educated') return 'educated'.tr;
    if (type == 'uneducated') return 'uneducated'.tr;
    return type[0].toUpperCase() + type.substring(1);
  }

  IconData _userTypeIcon(String type) {
    return type == 'educated'
        ? Icons.school_outlined
        : Icons.build_outlined;
  }

  Widget _dropdownField({
    required String value,
    required bool enabled,
    required bool isLoading,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: enabled ? AppColors.white : AppColors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: enabled ? AppColors.textDark : AppColors.textGray,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            isLoading
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.textGray,
                  ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = Get.find<AppSettingsService>().secondaryColor;
    return AuthBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const AuthLogoHeader(),
            Text(
              'seeker_register_title'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'create_profile_subtitle'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            AuthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile photo (existing feature)
                  Center(
                    child: GestureDetector(
                      onTap: controller.pickProfilePhoto,
                      child: Obx(() {
                        final path = controller.profileImagePath.value;
                        return Column(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: AppColors.greyLight,
                              backgroundImage: path.isNotEmpty
                                  ? FileImage(File(path))
                                  : null,
                              child: path.isEmpty
                                  ? const Icon(
                                      Icons.camera_alt_outlined,
                                      color: AppColors.textGray,
                                      size: 28,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              path.isEmpty
                                  ? 'upload_profile_photo'.tr
                                  : 'change_photo'.tr,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              '(${'optional'.tr})',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // I am / User Type
                  KeyedSubtree(
                    key: controller.userTypeFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  Text(
                    'i_am'.tr,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => Row(
                      children: controller.userTypes.map((type) {
                        final selected =
                            controller.selectedUserType.value == type;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              controller.selectedUserType.value = type;
                              controller.userTypeError.value = '';
                            },
                            child: Container(
                              margin: EdgeInsets.only(
                                right: type == 'educated' ? 10 : 0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Align(
                                    alignment: Alignment.topLeft,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.border,
                                          width: 1.5,
                                        ),
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.white,
                                      ),
                                      child: selected
                                          ? const Icon(
                                              Icons.circle,
                                              size: 8,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Icon(
                                    _userTypeIcon(type),
                                    size: 28,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textGray,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _userTypeLabel(type),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      height: 1.2,
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.textGray,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Obx(
                    () => controller.userTypeError.value.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              controller.userTypeError.value,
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

                  const SizedBox(height: 16),

                  KeyedSubtree(
                    key: controller.fullNameFieldKey,
                    child: AppTextField(
                    label: 'full_name'.tr,
                    hint: 'enter_full_name'.tr,
                    controller: controller.fullNameController,
                    focusNode: controller.fullNameFocus,
                    onChanged: (_) => controller.fullNameError.value = '',
                  ),
                  ),
                  Obx(
                    () => controller.fullNameError.value.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              controller.fullNameError.value,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                            ),
                          ),
                  ),

                  const SizedBox(height: 16),

                  AppTextField(
                    label: 'mobile_number'.tr,
                    hint: 'mobile_hint'.tr,
                    controller: controller.mobileController,
                    readOnly: true,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    prefix: const IndiaPhonePrefix(),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'otp_helper'.tr,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),

                  const SizedBox(height: 16),

                  KeyedSubtree(
                    key: controller.dobFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  AppTextField(
                    label: 'date_of_birth'.tr,
                    hint: 'dd_mm_yyyy'.tr,
                    controller: controller.dobController,
                    readOnly: true,
                    onTap: () => controller.pickDob(context),
                    suffix: const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),
                  Obx(
                    () => controller.dobError.value.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              controller.dobError.value,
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

                  const SizedBox(height: 16),

                  KeyedSubtree(
                    key: controller.addressFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  AppTextField(
                    label: 'current_address'.tr,
                    hint: 'enter_address'.tr,
                    controller: controller.addressController,
                    focusNode: controller.addressFocus,
                    onChanged: (_) => controller.addressError.value = '',
                  ),
                  Obx(
                    () => controller.addressError.value.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              controller.addressError.value,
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

                  const SizedBox(height: 16),

                  // City & Locality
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
                                fontSize: 14,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Obx(() {
                              final city = controller.selectedCity.value;
                              return _dropdownField(
                                value: city?.name ?? 'select_city'.tr,
                                enabled: true,
                                isLoading: controller.isLoadingCities.value,
                                onTap: () async {
                                  if (controller.isLoadingCities.value) {
                                    return;
                                  }
                                  final picked =
                                      await showSearchablePickerSheet<
                                          CityItem>(
                                    context: context,
                                    title: 'select_city'.tr,
                                    items: List<CityItem>.from(
                                      controller.cityList,
                                    ),
                                    labelOf: (c) => c.name,
                                    isLoading:
                                        controller.isLoadingCities.value,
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
                              );
                            }),
                            Obx(
                              () => controller.cityError.value.isEmpty
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        controller.cityError.value,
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
                                fontSize: 14,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Obx(() {
                              final locality =
                                  controller.selectedLocality.value;
                              final hasCity =
                                  controller.selectedCity.value != null;
                              return _dropdownField(
                                value: locality?.label ??
                                    (hasCity
                                        ? 'select_locality'.tr
                                        : 'select_city_first'.tr),
                                enabled: hasCity,
                                isLoading:
                                    controller.isLoadingLocalities.value,
                                onTap: () async {
                                  if (controller
                                      .isLoadingLocalities.value) {
                                    return;
                                  }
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
                                },
                              );
                            }),
                            Obx(
                              () => controller.localityError.value.isEmpty
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        controller.localityError.value,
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
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'gender'.tr,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => GenderSelector(
                      selected: controller.selectedGender.value,
                      onChanged: (g) =>
                          controller.selectedGender.value = g,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Obx(() {
                    final err = controller.errorMessage.value;
                    if (err.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        err,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }),

                  Obx(
                    () => AppButton(
                      text: 'continue'.tr,
                      isLoading: controller.isLoading.value,
                      backgroundColor: secondary.value,
                      onPressed: controller.submit,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
