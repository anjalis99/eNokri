import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/job_preferences_controller.dart';
import '../../controllers/localization_controller.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../services/app_settings_service.dart';
import '../../services/profile_completion_flow.dart';

class JobPreferencesView extends StatefulWidget {
  const JobPreferencesView({super.key});

  @override
  State<JobPreferencesView> createState() => _JobPreferencesViewState();
}

class _JobPreferencesViewState extends State<JobPreferencesView> {
  Worker? _openFormWorker;

  JobPreferencesController get controller =>
      Get.find<JobPreferencesController>();

  void _openForm(BuildContext context, {bool preserveErrors = false}) {
    if (!preserveErrors) {
      controller.prefillForm();
    }
    Get.bottomSheet(
      _JobPreferencesFormSheet(context: context),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
          'job_preferences_title'.tr,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ),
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              'field_helper_job_preferences'.tr,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
        if (controller.isPageLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (controller.pageError.value.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.textGray,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.pageError.value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textGray),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: controller.loadPreferences,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppSettingsService.to.primaryColor.value,
                      foregroundColor: AppSettingsService.to.textInverseColor.value,
                    ),
                    child: Text(
                      'retry'.tr,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return _buildBody(context);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Obx(() {
      if (!controller.hasExisting) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.work_outline,
                  color: AppColors.textGray,
                  size: 56,
                ),
                const SizedBox(height: 16),
                Text(
                  'no_job_preferences'.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textGray,
                  ),
                  textAlign: TextAlign.center,
                ),

              ],
            ),
          ),
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_SavedCard(context: context)],
        ),
      );
    });
  }
}

// ── Saved preferences card ────────────────────────────────────────────────────

class _SavedCard extends GetView<JobPreferencesController> {
  final BuildContext context;
  const _SavedCard({required this.context});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.work_outline,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'job_preferences_title'.tr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    controller.prefillForm();
                    Get.bottomSheet(
                      _JobPreferencesFormSheet(context: context),
                      isScrollControlled: true,
                      backgroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'edit'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Info rows
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() {
                  if (Get.isRegistered<LocalizationController>()) {
                    Get.find<LocalizationController>().currentLanguage.value;
                  }
                  return _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'experience_level_label'.tr,
                    value: controller.savedExperienceLevel.value.isEmpty
                        ? '—'
                        : (controller.savedExperienceLevel.value == 'fresher'
                            ? 'experience_level_fresher'.tr
                            : 'experience_level_experienced'.tr),
                  );
                }),
                const SizedBox(height: 10),
                Obx(() {
                  if (controller.savedExperienceLevel.value == 'fresher') {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      _InfoRow(
                        icon: Icons.timer_outlined,
                        label: 'experience_years_label'.tr,
                        value: controller.savedExpYears.value.isNotEmpty
                            ? '${controller.savedExpYears.value} ${'years'.tr}'
                            : '—',
                      ),
                      const SizedBox(height: 10),
                    ],
                  );
                }),
                Obx(
                  () => _InfoRow(
                    icon: Icons.currency_rupee_outlined,
                    label: 'expected_salary_label'.tr,
                    value: controller.savedExpSalary.value.isNotEmpty
                        ? '₹${controller.savedExpSalary.value}'
                        : '—',
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => _InfoRow(
                    icon: Icons.business_center_outlined,
                    label: 'preferred_job_type'.tr,
                    value: controller.savedJobType.value.isNotEmpty
                        ? controller.savedJobType.value
                        : '—',
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'preferred_location'.tr,
                    value: controller.savedLocation.value.isNotEmpty
                        ? controller.savedLocation.value
                        : '—',
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => _InfoRow(
                    icon: Icons.notes_outlined,
                    label: 'bio'.tr,
                    value: controller.savedBio.value.isNotEmpty
                        ? controller.savedBio.value
                        : '—',
                  ),
                ),
                const SizedBox(height: 16),
                // Resume section
                Text(
                  'resume_upload'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLabel,
                  ),
                ),
                const SizedBox(height: 8),
                Obx(() {
                  final url = controller.savedResumeUrl.value;
                  if (url.isNotEmpty) {
                    return _ResumePreviewTile(url: url);
                  }
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                      color: AppColors.inputBg,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          color: AppColors.textGray,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'no_resume'.tr,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 13, color: AppColors.textDark),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLabel,
                  ),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResumePreviewTile extends GetView<JobPreferencesController> {
  final String url;
  const _ResumePreviewTile({required this.url});

  @override
  Widget build(BuildContext context) {
    final fileName = url.split('/').last;
    return GestureDetector(
      onTap: () => controller.openResume(url),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
          color: AppColors.primaryLight,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Icon(
                Icons.picture_as_pdf,
                color: Colors.red.shade600,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName.isNotEmpty ? fileName : 'resume.pdf',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'tap_to_view'.tr,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            // Obx(() => controller.isRemovingResume.value
            //     ? const SizedBox(
            //         width: 20,
            //         height: 20,
            //         child: CircularProgressIndicator(
            //             strokeWidth: 2, color: Colors.red),
            //       )
            //     : GestureDetector(
            //         onTap: controller.confirmRemoveResume,
            //         child: Container(
            //           padding: const EdgeInsets.symmetric(
            //               horizontal: 10, vertical: 5),
            //           decoration: BoxDecoration(
            //             color: Colors.red.shade50,
            //             borderRadius: BorderRadius.circular(6),
            //             border: Border.all(color: Colors.red.shade200),
            //           ),
            //           child: Text(
            //             'remove'.tr,
            //             style: TextStyle(
            //                 fontSize: 12,
            //                 color: Colors.red.shade700,
            //                 fontWeight: FontWeight.w500),
            //           ),
            //         ),
            //       )),
          ],
        ),
      ),
    );
  }
}

// ── Form bottom sheet ─────────────────────────────────────────────────────────

class _JobPreferencesFormSheet extends GetView<JobPreferencesController> {
  final BuildContext context;
  const _JobPreferencesFormSheet({required this.context});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Obx(
                    () => Text(
                      controller.hasExisting
                          ? 'edit_job_preferences'.tr
                          : 'add_job_preferences'.tr,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textGray),
                  onPressed: AppUtils.safeBack,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Form content
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 100,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fresher / Experienced
                  KeyedSubtree(
                    key: controller.experienceLevelFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Obx(() {
                          if (Get.isRegistered<LocalizationController>()) {
                            Get.find<LocalizationController>()
                                .currentLanguage
                                .value;
                          }
                          return _FormLabel(
                            label: 'experience_level_title'.tr,
                          );
                        }),
                        const SizedBox(height: 8),
                        _ExperienceLevelSelector(),
                        Obx(() {
                          final err = controller.experienceLevelError.value;
                          if (err.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              err,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.red),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Experience Years — hidden for fresher
                  Obx(() {
                    if (controller.formExperienceLevel.value == 'fresher') {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        KeyedSubtree(
                          key: controller.expYearsFieldKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FormLabel(label: 'experience_years_label'.tr),
                              const SizedBox(height: 6),
                              _RxTextField(
                                rxValue: controller.formExpYears,
                                focusNode: controller.expYearsFocus,
                                errorText: controller.expYearsError,
                                hint: 'enter_experience_years'.tr,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  }),

                  // Expected Salary
                  KeyedSubtree(
                    key: controller.expSalaryFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FormLabel(label: 'expected_salary_label'.tr),
                        const SizedBox(height: 6),
                        _RxTextField(
                          rxValue: controller.formExpSalary,
                          focusNode: controller.expSalaryFocus,
                          errorText: controller.expSalaryError,
                          hint: 'enter_expected_salary'.tr,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          prefixText: '₹ ',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Preferred Job Type
                  KeyedSubtree(
                    key: controller.jobTypeFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FormLabel(label: 'preferred_job_type'.tr),
                        const SizedBox(height: 6),
                        _JobTypeDropdown(),
                        Obx(() {
                          final err = controller.jobTypeError.value;
                          if (err.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              err,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.red),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Preferred Location
                  KeyedSubtree(
                    key: controller.locationFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FormLabel(label: 'preferred_location'.tr),
                        const SizedBox(height: 6),
                        _RxTextField(
                          rxValue: controller.formLocation,
                          focusNode: controller.locationFocus,
                          errorText: controller.locationError,
                          hint: 'enter_preferred_location'.tr,
                          keyboardType: TextInputType.text,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Resume Upload
                  KeyedSubtree(
                    key: controller.resumeFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FormLabel(label: 'resume_upload'.tr),
                        const SizedBox(height: 6),
                        _ResumeUploadBox(context: context),
                        Obx(() {
                          final err = controller.resumeError.value;
                          if (err.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              err,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.red),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Bio
                  KeyedSubtree(
                    key: controller.bioFieldKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FormLabel(label: 'bio'.tr),
                        const SizedBox(height: 6),
                        _RxTextField(
                          rxValue: controller.formBio,
                          focusNode: controller.bioFocus,
                          errorText: controller.bioError,
                          hint: 'enter_bio'.tr,
                          maxLines: 4,
                          keyboardType: TextInputType.multiline,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Save button
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: controller.isFormLoading.value
                            ? null
                            : controller.saveChanges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppSettingsService.to.primaryColor.value,
                          disabledBackgroundColor: AppSettingsService.to.primaryColor.value
                              .withOpacity(0.6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: controller.isFormLoading.value
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: AppSettingsService.to.textInverseColor.value,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                controller.hasExisting
                                    ? 'update'.tr
                                    : 'save_changes'.tr,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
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
    );
  }
}

// ── Resume Upload Box ─────────────────────────────────────────────────────────

class _ResumeUploadBox extends GetView<JobPreferencesController> {
  final BuildContext context;
  const _ResumeUploadBox({required this.context});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pickedPath = controller.pickedResumePath.value;
      final pickedName = controller.pickedResumeFileName.value;
      final existing = controller.savedResumeUrl.value;

      return GestureDetector(
        onTap: controller.pickResumePdf,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: controller.resumeError.value.isNotEmpty
                  ? Colors.red.shade300
                  : (pickedPath.isNotEmpty || existing.isNotEmpty
                      ? AppColors.primary
                      : AppColors.border),
              style: BorderStyle.solid,
              width: 1.5,
            ),
            color: AppColors.inputBg,
          ),
          child: pickedPath.isNotEmpty
              ? Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Icon(
                        Icons.picture_as_pdf,
                        color: Colors.red.shade600,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pickedName.isNotEmpty ? pickedName : 'resume.pdf',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'change_file'.tr,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : existing.isNotEmpty
              ? Column(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppColors.primary,
                      size: 40,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'resume_uploaded'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'change_file'.tr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    const Icon(
                      Icons.cloud_upload_outlined,
                      size: 40,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'upload_resume'.tr,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'drop_files_here'.tr,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'pdf_only_hint'.tr,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
        ),
      );
    });
  }
}

// ── Experience Level Selector ─────────────────────────────────────────────────

class _ExperienceLevelSelector extends GetView<JobPreferencesController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Rebuild when language or selection changes so EN/HI labels stay correct.
      if (Get.isRegistered<LocalizationController>()) {
        Get.find<LocalizationController>().currentLanguage.value;
      }
      final options = controller.experienceLevelOptions;
      final selectedLevel = controller.formExperienceLevel.value;
      return Column(
        children: options.map((opt) {
          final selected = selectedLevel == opt.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => controller.selectExperienceLevel(opt.value),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: controller.experienceLevelError.value.isNotEmpty &&
                            !selected
                        ? Colors.red.shade300
                        : (selected ? AppColors.primary : AppColors.border),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 20,
                      color: selected ? AppColors.primary : AppColors.textGray,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opt.localizedLabel,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textDark,
                            ),
                          ),
                          if (opt.localizedDescription.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              opt.localizedDescription,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      );
    });
  }
}

// ── Job Type Dropdown ─────────────────────────────────────────────────────────

class _JobTypeDropdown extends GetView<JobPreferencesController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => DropdownButtonFormField<String>(
        value: controller.formJobType.value.isNotEmpty
            ? controller.formJobType.value
            : null,
        hint: Text(
          'select_job_type'.tr,
          style: const TextStyle(color: AppColors.textHint, fontSize: 14),
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.inputBg,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: controller.jobTypeError.value.isNotEmpty
                  ? Colors.red.shade300
                  : AppColors.border,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: controller.jobTypeError.value.isNotEmpty
                  ? Colors.red.shade300
                  : AppColors.border,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: controller.jobTypeError.value.isNotEmpty
                  ? Colors.red
                  : AppColors.primary,
              width: 1.5,
            ),
          ),
        ),
        items: JobPreferencesController.jobTypes
            .map(
              (type) => DropdownMenuItem(
                value: type,
                child: Text(
                  type,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) {
            controller.formJobType.value = val;
            controller.jobTypeError.value = '';
          }
        },
      ),
    );
  }
}

// ── Form label ────────────────────────────────────────────────────────────────

class _FormLabel extends StatelessWidget {
  final String label;
  const _FormLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textLabel,
      ),
    );
  }
}

// ── Reactive text field ───────────────────────────────────────────────────────

class _RxTextField extends StatefulWidget {
  final RxString rxValue;
  final FocusNode? focusNode;
  final RxString? errorText;
  final String hint;
  final int maxLines;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;

  const _RxTextField({
    required this.rxValue,
    this.focusNode,
    this.errorText,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.prefixText,
  });

  @override
  State<_RxTextField> createState() => _RxTextFieldState();
}

class _RxTextFieldState extends State<_RxTextField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.rxValue.value);
    _ctrl.addListener(() {
      widget.rxValue.value = _ctrl.text;
      if ((widget.errorText?.value ?? '').isNotEmpty) {
        widget.errorText?.value = '';
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final errorMsg = widget.errorText?.value ?? '';
      final hasError = errorMsg.isNotEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _ctrl,
            focusNode: widget.focusNode,
            maxLines: widget.maxLines,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixText: widget.prefixText,
              hintStyle:
                  const TextStyle(color: AppColors.textHint, fontSize: 14),
              filled: true,
              fillColor: AppColors.inputBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: hasError ? Colors.red.shade300 : AppColors.border,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: hasError ? Colors.red.shade300 : AppColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: hasError ? Colors.red : AppColors.primary,
                  width: 1.5,
                ),
              ),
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
    });
  }
}
