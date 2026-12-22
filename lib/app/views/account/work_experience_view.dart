import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/work_experience_controller.dart';
import '../../data/experience_model.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../services/app_settings_service.dart';
import '../../services/profile_completion_flow.dart';
import '../../widgets/expandable_description.dart';

class WorkExperienceView extends StatefulWidget {
  const WorkExperienceView({super.key});

  @override
  State<WorkExperienceView> createState() => _WorkExperienceViewState();
}

class _WorkExperienceViewState extends State<WorkExperienceView> {
  Worker? _openFormWorker;

  WorkExperienceController get controller =>
      Get.find<WorkExperienceController>();

  void _showAddSheet({ExperienceModel? editing, bool fromFlow = false}) {
    if (controller.isFresher) {
      AppUtils.showWarning('fresher_cannot_add_experience'.tr);
      return;
    }
    if (editing != null) {
      controller.startEdit(editing);
    } else {
      controller.clearForm();
      if (fromFlow) {
        controller.highlightEmptyFieldsForFlow();
      }
    }
    Get.bottomSheet(
      _AddExperienceSheet(controller: controller),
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
        _showAddSheet(fromFlow: true);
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Bar
            Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(16),
                  icon: const Icon(
                    Icons.chevron_left,
                    color: AppColors.textDark,
                    size: 28,
                  ),
                  onPressed: ProfileCompletionFlow.handleBack,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'work_experience_title'.tr,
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
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'work_experience_subtitle'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // "Your Experiences" header row — hidden for fresher
            Obx(() {
              if (controller.isFresher) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'your_experiences'.tr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _showAddSheet(),
                      child: Text(
                        'add_more'.tr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 16),

            // List area
            Expanded(
              child: Obx(() {
                if (controller.isPageLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (controller.isFresher) {
                  return _FresherSkipView(controller: controller);
                }
                if (controller.pageError.value.isNotEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 48,
                            color: AppColors.textGray.withOpacity(0.4),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            controller.pageError.value,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextButton(
                            onPressed: controller.fetchExperiences,
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.primary.withOpacity(
                                0.1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                            child: Text(
                              'retry'.tr,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (controller.experiences.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.work_outline_rounded,
                          size: 52,
                          color: AppColors.textGray.withOpacity(0.35),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'no_experiences'.tr,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: controller.experiences.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) {
                    final exp = controller.experiences[i];
                    return _ExperienceCard(
                      experience: exp,
                      onEdit: () => _showAddSheet(editing: exp),
                      onRemove: () => controller.confirmDelete(exp.id),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _FresherSkipView extends StatelessWidget {
  final WorkExperienceController controller;

  const _FresherSkipView({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.school_outlined,
            size: 56,
            color: AppColors.primary.withOpacity(0.7),
          ),
          const SizedBox(height: 18),
          Text(
            'fresher_experience_skip_title'.tr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'fresher_experience_skip_msg'.tr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 28),
          Obx(
            () => SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: controller.isSkipping.value
                    ? null
                    : controller.continueAsFresher,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      AppSettingsService.to.primaryColor.value,
                  disabledBackgroundColor: AppSettingsService
                      .to.primaryColor.value
                      .withOpacity(0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: controller.isSkipping.value
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: AppSettingsService
                              .to.textInverseColor.value,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        'continue'.tr,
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
    );
  }
}

// ──────────────────────────────────────────
// Experience Card
// ──────────────────────────────────────────
class _ExperienceCard extends StatelessWidget {
  final ExperienceModel experience;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _ExperienceCard({
    required this.experience,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  experience.jobTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  experience.companyName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                ExpandableDescription(
                  text: experience.responsibility,
                  maxLines: 3,
                  showChevron: false,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGray,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    GestureDetector(
                      onTap: onEdit,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'edit'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    GestureDetector(
                      onTap: onRemove,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 15,
                            color: Colors.red[700],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'remove'.tr,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.red[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Duration badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEFF5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              experience.durationLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────
// Add / Edit Experience Bottom Sheet
// ──────────────────────────────────────────
class _AddExperienceSheet extends StatelessWidget {
  final WorkExperienceController controller;

  const _AddExperienceSheet({required this.controller});

  Future<void> _pickDate(
    BuildContext context,
    RxString target,
    String initialValue,
  ) async {
    DateTime initial = DateTime.now();
    if (initialValue.isNotEmpty) {
      initial = DateTime.tryParse(initialValue) ?? DateTime.now();
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1980),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      target.value =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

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
            // Fixed header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Obx(
                    () => Text(
                      controller.editingExperience.value != null
                          ? 'edit'.tr
                          : 'add_experience'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: Get.back,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.textGray),
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.textGray,
                      ),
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
                    // Company Name
                    _SheetField(
                      fieldKey: controller.companyFieldKey,
                      focusNode: controller.companyFocus,
                      label: 'company_name'.tr,
                      hint: 'enter_company_name'.tr,
                      rxValue: controller.formCompany,
                      errorText: controller.companyError,
                    ),
                    const SizedBox(height: 16),

                    // Job Title
                    _SheetField(
                      fieldKey: controller.jobTitleFieldKey,
                      focusNode: controller.jobTitleFocus,
                      label: 'job_title_label'.tr,
                      hint: 'enter_job_title'.tr,
                      rxValue: controller.formJobTitle,
                      errorText: controller.jobTitleError,
                    ),
                    const SizedBox(height: 16),

                    // Start Date
                    KeyedSubtree(
                      key: controller.startedAtFieldKey,
                      child: Obx(
                        () => _DateField(
                          label: 'start_date'.tr,
                          value: controller.formStartedAt.value,
                          errorMessage: controller.startedAtError.value,
                          onTap: () => _pickDate(
                            context,
                            controller.formStartedAt,
                            controller.formStartedAt.value,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Is Current toggle
                    Obx(
                      () => Row(
                        children: [
                          Expanded(
                            child: Text(
                              'is_current_work'.tr,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: controller.formIsCurrent.value,
                            onChanged: (v) =>
                                controller.formIsCurrent.value = v,
                            activeColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),

                    // End Date (shown if not current)
                    Obx(
                      () => controller.formIsCurrent.value
                          ? const SizedBox.shrink()
                          : Column(
                              children: [
                                const SizedBox(height: 16),
                                KeyedSubtree(
                                  key: controller.endedAtFieldKey,
                                  child: _DateField(
                                    label: 'end_date'.tr,
                                    value: controller.formEndedAt.value,
                                    errorMessage:
                                        controller.endedAtError.value,
                                    onTap: () => _pickDate(
                                      context,
                                      controller.formEndedAt,
                                      controller.formEndedAt.value,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 16),

                    // Responsibility
                    _SheetField(
                      fieldKey: controller.responsibilityFieldKey,
                      focusNode: controller.responsibilityFocus,
                      label: 'job_responsibility'.tr,
                      hint: 'enter_responsibility'.tr,
                      rxValue: controller.formResponsibility,
                      maxLines: 3,
                      errorText: controller.responsibilityError,
                    ),
                    const SizedBox(height: 24),

                    // Submit button
                    Obx(() {
                      final isEditing =
                          controller.editingExperience.value != null;
                      final isLoading = controller.isFormLoading.value;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : controller.addOrUpdateExperience,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                AppSettingsService.to.primaryColor.value,
                            foregroundColor:
                                AppSettingsService.to.textInverseColor.value,
                            disabledBackgroundColor: AppSettingsService
                                .to
                                .primaryColor
                                .value
                                .withOpacity(0.6),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppSettingsService
                                        .to
                                        .textInverseColor
                                        .value,
                                  ),
                                )
                              : Text(
                                  isEditing ? 'update'.tr : 'add_to_list'.tr,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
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
}

// ── Date picker field ───────────────────────────────────────────────────────
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final String? errorMessage;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorMessage != null && errorMessage!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textLabel,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.inputBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError ? Colors.red.shade300 : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? 'yyyy-mm-dd' : value,
                    style: TextStyle(
                      fontSize: 15,
                      color: value.isEmpty
                          ? AppColors.textHint
                          : AppColors.textDark,
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorMessage!,
              style: const TextStyle(fontSize: 12, color: Colors.red),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Text field (reactive) ───────────────────────────────────────────────────
class _SheetField extends StatefulWidget {
  final Key? fieldKey;
  final FocusNode? focusNode;
  final String label;
  final String hint;
  final RxString rxValue;
  final RxString errorText;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;

  const _SheetField({
    this.fieldKey,
    this.focusNode,
    required this.label,
    required this.hint,
    required this.rxValue,
    required this.errorText,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.maxLines = 1,
  });

  @override
  State<_SheetField> createState() => _SheetFieldState();
}

class _SheetFieldState extends State<_SheetField> {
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
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textLabel,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 6),
        Obx(() {
          final errorMsg = widget.errorText.value;
          final hasError = errorMsg.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _ctrl,
                focusNode: widget.focusNode,
                keyboardType: widget.keyboardType,
                inputFormatters: widget.inputFormatters,
                maxLines: widget.maxLines,
                onChanged: (v) {
                  widget.rxValue.value = v;
                  if (hasError) widget.errorText.value = '';
                },
                style: const TextStyle(fontSize: 15, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textHint,
                  ),
                  filled: true,
                  fillColor: AppColors.inputBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: hasError ? Colors.red.shade300 : AppColors.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: hasError ? Colors.red.shade300 : AppColors.border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: hasError ? Colors.red : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              if (hasError) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    errorMsg,
                    style: const TextStyle(fontSize: 12, color: Colors.red),
                  ),
                ),
              ],
            ],
          );
        }),
      ],
    ),
    );
  }
}
