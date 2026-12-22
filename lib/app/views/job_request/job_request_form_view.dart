import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/job_request_form_controller.dart';
import '../../data/job_category_model.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/searchable_picker_sheet.dart';

class JobRequestFormView extends GetView<JobRequestFormController> {
  const JobRequestFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.textDark,
              size: 28,
            ),
            onPressed: AppUtils.safeBack,
          ),
          // Balance leading so icon+title stay visually centered.
          actions: const [SizedBox(width: 56)],
          title: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 22,
                color: AppColors.orange,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  AppUtils.tr('job_request_form_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        body: Obx(() {
          if (controller.isInitializing.value) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.12),
                        AppColors.orange.withOpacity(0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.18),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          size: 22,
                          color: AppColors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppUtils.tr('job_request_form_title'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppUtils.tr('job_request_form_subtitle'),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textDark.withOpacity(0.78),
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SectionCard(
                  title: AppUtils.tr('job_details_section'),
                  icon: Icons.work_outline_rounded,
                  accentColor: AppColors.primary,
                  accentBg: AppColors.primaryLight,
                  children: [
                    KeyedSubtree(
                      key: controller.categoryFieldKey,
                      child: Obx(
                        () => _buildPickerField(
                          context: context,
                          label: AppUtils.tr('select_category'),
                          icon: Icons.category_outlined,
                          iconColor: AppColors.primary,
                          iconBg: AppColors.primaryLight,
                          errorObs: controller.parentCategoryError,
                          isLoading: controller.isLoadingCategories.value,
                          selectedLabel:
                              controller.selectedParentCategory.value?.displayName,
                          onTap: () async {
                            if (controller.isLoadingCategories.value) return;
                            if (controller.parentCategories.isEmpty) {
                              await controller.reloadCategories();
                            }
                            if (!context.mounted) return;
                            if (controller.parentCategories.isEmpty) {
                              AppUtils.showWarning(
                                controller.categoriesEmptyHint.value.isNotEmpty
                                    ? controller.categoriesEmptyHint.value
                                    : AppUtils.tr('categories_api_empty'),
                              );
                              return;
                            }
                            final picked =
                                await showSearchablePickerSheet<JobCategory>(
                              context: context,
                              title: AppUtils.tr('select_category'),
                              items: List<JobCategory>.from(
                                controller.parentCategories,
                              ),
                              labelOf: (c) => c.displayName,
                              isLoading: controller.isLoadingCategories.value,
                              emptyText: AppUtils.tr('no_category_found'),
                            );
                            if (context.mounted && picked != null) {
                              controller.onParentCategorySelected(picked);
                            }
                          },
                        ),
                      ),
                    ),
                    Obx(() {
                      final hint = controller.categoriesEmptyHint.value;
                      if (hint.isEmpty ||
                          controller.parentCategories.isNotEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                hint,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red.shade700,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: controller.isLoadingCategories.value
                                  ? null
                                  : controller.reloadCategories,
                              child: Text(AppUtils.tr('retry_load_categories')),
                            ),
                          ],
                        ),
                      );
                    }),
                    Obx(() {
                      if (!controller.needsSubcategory) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: [
                          const SizedBox(height: 14),
                          KeyedSubtree(
                            key: controller.subcategoryFieldKey,
                            child: Obx(
                              () => _buildPickerField(
                                context: context,
                                label: AppUtils.tr('select_subcategory'),
                                icon: Icons.layers_outlined,
                                iconColor: AppColors.info,
                                iconBg: const Color(0xFFE3F2FD),
                                errorObs: controller.subcategoryError,
                                isLoading: false,
                                selectedLabel:
                                    controller.selectedSubcategory.value?.name,
                                enabled: controller
                                        .selectedParentCategory.value !=
                                    null,
                                onTap: () async {
                                  if (controller.selectedParentCategory.value ==
                                      null) {
                                    return;
                                  }
                                  final picked = await showSearchablePickerSheet<
                                      SubcategoryModel>(
                                    context: context,
                                    title: AppUtils.tr('select_subcategory'),
                                    items: List<SubcategoryModel>.from(
                                      controller.subcategories,
                                    ),
                                    labelOf: (s) => s.name,
                                    emptyText:
                                        AppUtils.tr('no_subcategory_found'),
                                  );
                                  if (context.mounted && picked != null) {
                                    controller.onSubcategorySelected(picked);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 14),
                    KeyedSubtree(
                      key: controller.descriptionFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel(
                            AppUtils.tr('job_request_description'),
                            icon: Icons.description_outlined,
                            iconColor: AppColors.orange,
                            iconBg: const Color(0xFFFFF3E0),
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            hint: AppUtils.tr('description_hint'),
                            controller: controller.descriptionController,
                            focusNode: controller.descriptionFocus,
                            maxLines: 4,
                            onChanged: (_) =>
                                controller.descriptionError.value = '',
                          ),
                          _errorText(controller.descriptionError),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: AppUtils.tr('personal_details_section'),
                  icon: Icons.person_outline_rounded,
                  accentColor: AppColors.orange,
                  accentBg: const Color(0xFFFFF3E0),
                  children: [
                    KeyedSubtree(
                      key: controller.fullNameFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel(
                            AppUtils.tr('full_name'),
                            icon: Icons.badge_outlined,
                            iconColor: const Color(0xFF7B1FA2),
                            iconBg: const Color(0xFFF3E5F5),
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            hint: AppUtils.tr('enter_full_name'),
                            controller: controller.fullNameController,
                            focusNode: controller.fullNameFocus,
                            onChanged: (_) =>
                                controller.fullNameError.value = '',
                          ),
                          _errorText(controller.fullNameError),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    KeyedSubtree(
                      key: controller.mobileFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel(
                            AppUtils.tr('mobile_number'),
                            icon: Icons.phone_android_outlined,
                            iconColor: AppColors.success,
                            iconBg: const Color(0xFFE8F5E9),
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            hint: AppUtils.tr('enter_mobile_number'),
                            controller: controller.mobileController,
                            focusNode: controller.mobileFocus,
                            keyboardType: TextInputType.phone,
                            prefix: const Padding(
                              padding: EdgeInsets.only(left: 14, right: 6),
                              child: Text(
                                '+91',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            onChanged: (_) => controller.mobileError.value = '',
                          ),
                          _errorText(controller.mobileError),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    KeyedSubtree(
                      key: controller.dobFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel(
                            AppUtils.tr('date_of_birth'),
                            icon: Icons.cake_outlined,
                            iconColor: const Color(0xFF00897B),
                            iconBg: const Color(0xFFE0F2F1),
                          ),
                          const SizedBox(height: 6),
                          AppTextField(
                            hint: AppUtils.tr('dd_mm_yyyy'),
                            controller: controller.dobController,
                            readOnly: true,
                            onTap: () => controller.pickDob(context),
                          ),
                          _errorText(controller.dobError),
                        ],
                      ),
                    ),
                    if (controller.isEducated) ...[
                      const SizedBox(height: 14),
                      KeyedSubtree(
                        key: controller.resumeFieldKey,
                        child: _buildResumeField(),
                      ),
                    ],
                    KeyedSubtree(
                      key: controller.locationFieldKey,
                      child: _errorText(controller.locationError),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Obx(
                  () => AppButton(
                    text: AppUtils.tr('submit_job_request'),
                    isLoading: controller.isSubmitting.value,
                    onPressed: controller.submit,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildResumeField() {
    return Obx(() {
      final hasError = controller.resumeError.value.isNotEmpty;
      final displayName = controller.displayResumeName;
      final hasFile = displayName.isNotEmpty;
      final isLoading = controller.isLoadingResume.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(
            AppUtils.tr('resume'),
            icon: Icons.picture_as_pdf_outlined,
            iconColor: const Color(0xFFE53935),
            iconBg: const Color(0xFFFFEBEE),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: isLoading ? null : controller.pickResume,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasError
                      ? Colors.red
                      : const Color(0xFFE53935).withOpacity(0.25),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: isLoading
                        ? const Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : Text(
                            hasFile
                                ? displayName
                                : AppUtils.tr('tap_to_upload_resume'),
                            style: TextStyle(
                              fontSize: 14,
                              color: hasFile
                                  ? AppColors.textDark
                                  : AppColors.textHint,
                              fontWeight:
                                  hasFile ? FontWeight.w500 : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  if (!isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        hasFile ? AppUtils.tr('change') : AppUtils.tr('browse'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE53935),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (controller.savedResumeUrl.value.isNotEmpty &&
              controller.pickedResumeFileName.value.isEmpty) ...[
            const SizedBox(height: 4),
            Text(
              AppUtils.tr('resume_from_profile'),
              style: const TextStyle(fontSize: 11, color: AppColors.textGray),
            ),
          ],
          _errorText(controller.resumeError),
        ],
      );
    });
  }

  Widget _buildLabel(
    String text, {
    IconData? icon,
    Color? iconColor,
    Color? iconBg,
  }) {
    return Row(
      children: [
        if (icon != null && iconColor != null && iconBg != null) ...[
          _FieldIconBadge(
            icon: icon,
            iconColor: iconColor,
            iconBg: iconBg,
            size: 28,
            iconSize: 15,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _errorText(RxString errorObs) {
    return Obx(
      () => errorObs.value.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                errorObs.value,
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
            ),
    );
  }

  Widget _buildPickerField({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required RxString errorObs,
    required bool isLoading,
    required String? selectedLabel,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(
          label,
          icon: icon,
          iconColor: iconColor,
          iconBg: iconBg,
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: enabled && !isLoading ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: enabled
                    ? iconColor.withOpacity(0.25)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selectedLabel ?? AppUtils.tr('select'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selectedLabel != null
                          ? FontWeight.w500
                          : FontWeight.normal,
                      color: selectedLabel != null
                          ? AppColors.textDark
                          : AppColors.textGray,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isLoading)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                else
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: AppColors.textGray,
                  ),
              ],
            ),
          ),
        ),
        _errorText(errorObs),
      ],
    );
  }
}

class _FieldIconBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final double size;
  final double iconSize;

  const _FieldIconBadge({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.size = 36,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(size > 32 ? 10 : 8),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: accentBg.withOpacity(0.55),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accentColor,
                        accentColor.withOpacity(0.75),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withOpacity(0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: accentColor.withOpacity(0.95),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
