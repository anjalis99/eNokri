import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/education_controller.dart';
import '../../data/certification_model.dart';
import '../../themes/app_colors.dart';
import '../../services/app_settings_service.dart';
import '../../services/profile_completion_flow.dart';
import '../../widgets/education_type_change_section.dart';

class EducationView extends StatefulWidget {
  const EducationView({super.key});

  @override
  State<EducationView> createState() => _EducationViewState();
}

class _EducationViewState extends State<EducationView> {
  Worker? _openFormWorker;

  EducationController get controller => Get.find<EducationController>();

  void _openForm(BuildContext context, {bool preserveErrors = false}) {
    if (!preserveErrors) {
      controller.prefillForm();
    }
    Get.bottomSheet(
      _EducationFormSheet(controller: controller),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  void initState() {
    super.initState();
    void openIfNeeded(bool open) {
      if (!open || !mounted) return;
      controller.requestOpenForm.value = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (Get.isBottomSheetOpen == true) return;
        _openForm(context, preserveErrors: true);
      });
    }

    _openFormWorker = ever<bool>(controller.requestOpenForm, openIfNeeded);
    if (controller.requestOpenForm.value) {
      openIfNeeded(true);
    }
  }

  @override
  void dispose() {
    _openFormWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Obx(() {
        if (controller.isPageLoading.value ||
            controller.pageError.value.isNotEmpty ||
            controller.hasExisting) {
          return const SizedBox.shrink();
        }
        return FloatingActionButton(
          onPressed: () => _openForm(context),
          backgroundColor: AppSettingsService.to.primaryColor.value,
          child: Icon(Icons.add, color: AppSettingsService.to.textInverseColor.value),
        );
      }),
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(16),
                  icon: const Icon(Icons.chevron_left,
                      color: AppColors.textDark, size: 28),
                  onPressed: ProfileCompletionFlow.handleBack,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'education_details'.tr,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 56),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'education_subtitle'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
            ),

            // Body
            Expanded(
              child: Obx(() {
                if (controller.isPageLoading.value) {
                  return const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (controller.pageError.value.isNotEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wifi_off_rounded,
                              size: 48,
                              color: AppColors.textGray.withOpacity(0.4)),
                          const SizedBox(height: 14),
                          Text(controller.pageError.value,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14, color: AppColors.textGray)),
                          const SizedBox(height: 18),
                          TextButton(
                            onPressed: controller.retry,
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  AppColors.primary.withOpacity(0.1),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                            ),
                            child: Text('retry'.tr,
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // If nothing saved yet, show empty state
                if (!controller.hasExisting) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      children: [
                        Obx(() {
                          final change = controller.educationTypeChange.value;
                          if (change == null &&
                              controller.userType.value.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return EducationTypeChangeSection(
                            change: change,
                            currentUserType: controller.userType.value,
                            isSwitching:
                                controller.isSwitchingUserType.value,
                            onSwitchRequested: controller.switchUserType,
                          );
                        }),
                        const SizedBox(height: 40),
                        Icon(Icons.school_outlined,
                            size: 52,
                            color: AppColors.textGray.withOpacity(0.35)),
                        const SizedBox(height: 14),
                        Text('no_education_added'.tr,
                            style: const TextStyle(
                                fontSize: 15, color: AppColors.textGray)),
                      ],
                    ),
                  );
                }

                // Show saved education card
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() {
                        final change = controller.educationTypeChange.value;
                        if (change == null &&
                            controller.userType.value.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return EducationTypeChangeSection(
                          change: change,
                          currentUserType: controller.userType.value,
                          isSwitching: controller.isSwitchingUserType.value,
                          onSwitchRequested: controller.switchUserType,
                        );
                      }),
                      // Education summary card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    controller.savedQualification.value,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _openForm(context),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.edit_outlined,
                                          size: 16, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Text('edit'.tr,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (controller.savedCourseName.value.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  controller.savedCourseName.value,
                                  style: const TextStyle(
                                      fontSize: 14, color: AppColors.primary,
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                            if (controller.savedUniversity.value.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  controller.savedUniversity.value,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textGray),
                                ),
                              ),
                            if (controller.savedPassingYear.value.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${'passing_year'.tr}: ${controller.savedPassingYear.value}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textGray),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Saved certifications
                      if (controller.savedCertifications.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text('additional_certs'.tr,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark)),
                        const SizedBox(height: 12),
                        ...controller.savedCertifications.map((cert) =>
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CertDocCard(cert: cert),
                            )),
                      ],
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),


    );
  }
}

// ── Saved certification document card ─────────────────────────────────────────
class _CertDocCard extends StatelessWidget {
  final CertificationModel cert;
  const _CertDocCard({required this.cert});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: AppColors.border, style: BorderStyle.solid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined,
                  size: 18, color: AppColors.textGray),
              const SizedBox(width: 8),
              Text(cert.name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark)),
            ],
          ),
          if (cert.documentUrl != null && cert.documentUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  cert.documentUrl!,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 60,
                    color: AppColors.border,
                    child: const Center(
                        child: Icon(Icons.broken_image_outlined,
                            color: AppColors.textGray)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Education Form Bottom Sheet ────────────────────────────────────────────────
class _EducationFormSheet extends StatelessWidget {
  final EducationController controller;
  const _EducationFormSheet({required this.controller});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Sheet header (fixed, not scrollable)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Obx(() => Text(
                        controller.hasExisting
                            ? 'edit'.tr
                            : 'add_education'.tr,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      )),
                  GestureDetector(
                    onTap: Get.back,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.textGray),
                      ),
                      child: const Icon(Icons.close,
                          size: 18, color: AppColors.textGray),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Scrollable form content
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 100,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Highest Qualification dropdown
                    KeyedSubtree(
                      key: controller.qualificationFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('highest_qualification'.tr),
                          const SizedBox(height: 6),
                          Obx(() {
                            final hasError =
                                controller.qualificationError.value.isNotEmpty;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _QualificationDropdown(
                                  value: controller
                                          .formQualification.value.isEmpty
                                      ? null
                                      : controller.formQualification.value,
                                  hasError: hasError,
                                  onChanged: (v) {
                                    controller.formQualification.value =
                                        v ?? '';
                                    controller.qualificationError.value = '';
                                  },
                                ),
                                if (hasError)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      controller.qualificationError.value,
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
                    const SizedBox(height: 16),

                    // Course Name
                    _ReactiveTextField(
                      fieldKey: controller.courseNameFieldKey,
                      focusNode: controller.courseNameFocus,
                      label: 'course_name'.tr,
                      hint: 'enter_course_name'.tr,
                      rxValue: controller.formCourseName,
                      errorText: controller.courseNameError,
                    ),
                    const SizedBox(height: 16),

                    // University / Board
                    _ReactiveTextField(
                      fieldKey: controller.universityFieldKey,
                      focusNode: controller.universityFocus,
                      label: 'university_board'.tr,
                      hint: 'enter_university'.tr,
                      rxValue: controller.formUniversity,
                      errorText: controller.universityError,
                    ),
                    const SizedBox(height: 16),

                    // Passing Year
                    KeyedSubtree(
                      key: controller.passingYearFieldKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('passing_year'.tr),
                          const SizedBox(height: 6),
                          Obx(() {
                            final hasError =
                                controller.passingYearError.value.isNotEmpty;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () => controller.pickYear(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 15),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: hasError
                                            ? Colors.red.shade300
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          controller.formPassingYear.value
                                                  .isEmpty
                                              ? 'select_year'.tr
                                              : controller
                                                  .formPassingYear.value,
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: controller.formPassingYear
                                                    .value.isEmpty
                                                ? AppColors.textHint
                                                : AppColors.textDark,
                                          ),
                                        ),
                                        const Icon(
                                            Icons.calendar_today_outlined,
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
                                      controller.passingYearError.value,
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
                    const SizedBox(height: 20),

                    // Additional Certifications
                    Text('additional_certs'.tr,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark)),
                    const SizedBox(height: 6),
                    Text('cert_select_hint'.tr,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textGray)),
                    const SizedBox(height: 12),

                    // Chip grid
                    Obx(() {
                      if (controller.allCertifications.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            controller.allCertifications.map((cert) {
                          final isSelected = controller.selectedCertIds
                              .contains(cert.id);
                          return GestureDetector(
                            onTap: () =>
                                controller.toggleCertification(cert.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : const Color(0xFFCCCCCC),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    cert.name,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    isSelected
                                        ? Icons.check
                                        : Icons.add,
                                    size: 14,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textGray,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    }),

                    // Upload sections for selected certifications
                    Obx(() {
                      if (controller.selectedCertIds.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final selected = controller.allCertifications
                          .where((c) =>
                              controller.selectedCertIds.contains(c.id))
                          .toList();
                      return Column(
                        children: [
                          const SizedBox(height: 16),
                          ...selected.map((cert) => _CertUploadTile(
                              cert: cert, controller: controller)),
                        ],
                      );
                    }),

                    const SizedBox(height: 24),

                    // Save / Update button
                    Obx(() {
                      final isLoading = controller.isFormLoading.value;
                      final isEdit = controller.hasExisting;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              isLoading ? null : controller.saveChanges,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                AppSettingsService.to.primaryColor.value,
                            foregroundColor: AppSettingsService
                                .to.textInverseColor.value,
                            disabledBackgroundColor: AppSettingsService
                                .to.primaryColor.value
                                .withOpacity(0.6),
                            padding: const EdgeInsets.symmetric(
                                vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28)),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppSettingsService
                                          .to.textInverseColor.value),
                                )
                              : Text(
                                  isEdit
                                      ? 'update'.tr
                                      : 'save_changes'.tr,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600),
                                ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textLabel,
          fontWeight: FontWeight.w400,
        ),
      );
}

// ── Certification upload tile ──────────────────────────────────────────────────
class _CertUploadTile extends StatelessWidget {
  final CertificationModel cert;
  final EducationController controller;
  const _CertUploadTile(
      {required this.cert, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final localPath = controller.pickedDocuments[cert.id];
      final existingUrl = controller.existingDocUrls[cert.id];

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.border,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 16, color: AppColors.textGray),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cert.name,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark),
                    ),
                  ),
                  // Remove button
                  TextButton.icon(
                    onPressed: () =>
                        controller.removeCertification(cert.id),
                    icon: const Icon(Icons.close,
                        size: 14, color: Colors.red),
                    label: Text('remove'.tr,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.red)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),

            // File preview / picker
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Show local picked image
                  if (localPath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        File(localPath),
                        height: 90,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ] else if (existingUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(
                        existingUrl,
                        height: 90,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Choose File button
                  GestureDetector(
                    onTap: () =>
                        controller.showPickerDialog(cert.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.inputBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.upload_file_outlined,
                              size: 18, color: AppColors.textGray),
                          const SizedBox(width: 8),
                          Text(
                            localPath != null
                                ? localPath.split('/').last
                                : existingUrl != null
                                    ? 'change_file'.tr
                                    : 'choose_file'.tr,
                            style: TextStyle(
                              fontSize: 13,
                              color: localPath != null
                                  ? AppColors.textDark
                                  : AppColors.textGray,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'jpg_png_pdf_hint'.tr,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textGray),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ── Qualification dropdown ─────────────────────────────────────────────────────
class _QualificationDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool hasError;
  const _QualificationDropdown({
    required this.value,
    required this.onChanged,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasError ? Colors.red.shade300 : AppColors.border,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text('select_qualification'.tr,
              style: const TextStyle(
                  fontSize: 15, color: AppColors.textHint)),
          icon: const Icon(Icons.keyboard_arrow_down,
              color: AppColors.textGray),
          style: const TextStyle(
              fontSize: 15, color: AppColors.textDark),
          items: EducationController.qualifications
              .map((q) => DropdownMenuItem(value: q, child: Text(q)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// ── Reactive text field ────────────────────────────────────────────────────────
class _ReactiveTextField extends StatefulWidget {
  final Key? fieldKey;
  final FocusNode? focusNode;
  final String label;
  final String hint;
  final RxString rxValue;
  final RxString? errorText;
  final int maxLines;

  const _ReactiveTextField({
    this.fieldKey,
    this.focusNode,
    required this.label,
    required this.hint,
    required this.rxValue,
    this.errorText,
    this.maxLines = 1,
  });

  @override
  State<_ReactiveTextField> createState() => _ReactiveTextFieldState();
}

class _ReactiveTextFieldState extends State<_ReactiveTextField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.rxValue.value);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: widget.fieldKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textLabel,
                  fontWeight: FontWeight.w400)),
          const SizedBox(height: 6),
          Obx(() {
            final errorMsg = widget.errorText?.value ?? '';
            final hasError = errorMsg.isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _ctrl,
                  focusNode: widget.focusNode,
                  maxLines: widget.maxLines,
                  onChanged: (v) {
                    widget.rxValue.value = v;
                    if (hasError) widget.errorText?.value = '';
                  },
                  style: const TextStyle(
                      fontSize: 15, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: const TextStyle(
                        fontSize: 15, color: AppColors.textHint),
                    filled: true,
                    fillColor: AppColors.inputBg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: hasError
                              ? Colors.red.shade300
                              : AppColors.border,
                        )),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: hasError
                              ? Colors.red.shade300
                              : AppColors.border,
                        )),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: hasError ? Colors.red : AppColors.primary,
                          width: 1.5,
                        )),
                  ),
                ),
                if (hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      errorMsg,
                      style: const TextStyle(fontSize: 12, color: Colors.red),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

