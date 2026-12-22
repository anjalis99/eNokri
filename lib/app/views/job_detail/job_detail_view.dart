import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/job_detail_controller.dart';
import '../../data/user_storage.dart';
import '../../services/profile_gate.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/form_focus_helper.dart';
import '../../../shared/guidance/screen_intro_header.dart';
import '../../services/app_settings_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/expandable_description.dart';
import '../../widgets/application_rejection_reason.dart';
import '../../widgets/job_logo.dart';
import '../../widgets/skill_chip.dart';

class JobDetailView extends GetView<JobDetailController> {
  const JobDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final job = controller.job;
    final secondary = Get.find<AppSettingsService>().secondaryColor;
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
          onPressed: AppUtils.safeBack,
        ),
        title: Text(
          'job_details_title'.tr,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScreenIntroHeader(
                    title: '',
                    subtitle: 'job_details_intro'.tr,
                    padding: const EdgeInsets.only(bottom: 12),
                  ),
                  // Summary card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 4, color: AppColors.primary),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 16, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCompanyLogo(job.companyLogo, 54),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Obx(() => Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Align(
                                                    alignment: AlignmentDirectional.topStart,
                                                    child: controller.categoryLabel.isEmpty
                                                        ? const SizedBox.shrink()
                                                        : _DetailCategoryChip(
                                                            label: controller.categoryLabel,
                                                          ),
                                                  ),
                                                ),
                                                if (job.date.isNotEmpty)
                                                  const SizedBox(width: 8),
                                                if (job.date.isNotEmpty)
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .calendar_today_outlined,
                                                        size: 12,
                                                        color:
                                                            AppColors.textGray,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        job.date,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: AppColors
                                                              .textGray,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            )),
                                            const SizedBox(height: 8),
                                            Text(
                                              job.title,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1A2B4A),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Obx(() => Text(
                                              controller.employerName,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors.textGray,
                                              ),
                                            )),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 16,
                                        color: AppColors.textGray,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          job.location,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textGray,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    job.salaryRange,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFEEEEEE),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _MetaCircleItem(
                                          icon: Icons.access_time_outlined,
                                          label: job.jobType,
                                        ),
                                      ),
                                      Expanded(
                                        child: _MetaCircleItem(
                                          icon: Icons.people_outline,
                                          label: job.openingsLabel.isNotEmpty
                                              ? job.openingsLabel
                                              : '${job.positions} Positions',
                                        ),
                                      ),
                                      if (job.experience.isNotEmpty)
                                        Expanded(
                                          child: _MetaCircleItem(
                                            icon: Icons.star_border_rounded,
                                            label: job.experience,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Obx(() {
                    final reason = controller.rejectionReason;
                    if (reason == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: ApplicationRejectionReason(reason: reason),
                    );
                  }),

                  // Job Description
                  _SectionTitle('job_description'.tr),
                  const SizedBox(height: 8),
                  ExpandableDescription(text: job.description),
                  const SizedBox(height: 20),

                  // Required Qualifications
                  if (job.qualifications.isNotEmpty) ...[
                    _SectionTitle('required_qualifications'.tr),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: job.qualifications
                            .map(
                              (q) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: const BoxDecoration(
                                        color: AppColors.orange,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        q,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textDark,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Required Skills
                  if (job.skills.isNotEmpty) ...[
                    _SectionTitle('required_skills'.tr),
                    const SizedBox(height: 10),
                    Wrap(
                      children: job.skills
                          .map((s) => SkillChip(label: s))
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Employer Message
                  if (job.employerMessage.isNotEmpty) ...[
                    _SectionTitle('employer_message'.tr),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.inputBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        job.employerMessage,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textGray,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom Apply Now bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Obx(
                () => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: controller.isCheckingAvailability.value ||
                            controller.applicationBlockMessageKey != null
                        ? null
                        : () async {
                            if (controller.isCheckingAvailability.value) return;
                            await controller.refreshApplicationAvailability();
                            if (!context.mounted ||
                                controller.applicationBlockMessageKey != null) {
                              return;
                            }
                            final ok = await ProfileGate.ensureCanProceed(
                              descriptionKey: 'complete_profile_for_apply_desc',
                            );
                            if (!ok || !context.mounted ||
                                controller.applicationBlockMessageKey != null ||
                                Get.isBottomSheetOpen == true) {
                              return;
                            }
                            controller.prepareSavedResume();
                            Get.bottomSheet(
                              const _ApplyNowSheet(),
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: secondary.value,
                      foregroundColor:
                          AppSettingsService.to.textInverseColor.value,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      controller.applicationActionLabelKey.tr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyLogo(String? url, double size) {
    if (url != null && url.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => JobLogo(size: size),
        ),
      );
    }
    return JobLogo(size: size);
  }
}

class _DetailCategoryChip extends StatelessWidget {
  final String label;
  const _DetailCategoryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.orange,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _MetaCircleItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaCircleItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0xFFEBF3FF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
    );
  }
}

// ??????????????????????????????????????????
// Apply Now Bottom Sheet
// ??????????????????????????????????????????
class _ApplyNowSheet extends StatefulWidget {
  const _ApplyNowSheet();

  @override
  State<_ApplyNowSheet> createState() => _ApplyNowSheetState();
}

class _ApplyNowSheetState extends State<_ApplyNowSheet> {
  final _ctrl = Get.find<JobDetailController>();
  bool _isUneducated = false;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _mobileCtrl;
  final _descCtrl = TextEditingController();
  final _nameFocus = FocusNode();

  final _nameFieldKey = GlobalKey();
  final _dobFieldKey = GlobalKey();
  final _resumeFieldKey = GlobalKey();

  String _dobDisplay = '';
  String _dobForApi = '';

  String _resumePath = '';
  String _resumeFileName = '';

  String? _nameError;
  String? _dobError;
  String? _resumeError;

  @override
  void initState() {
    super.initState();
    final storage = UserStorage();
    _isUneducated = storage.userType.toLowerCase() == 'uneducated';
    _nameCtrl = TextEditingController(text: storage.fullName);
    _mobileCtrl = TextEditingController(text: storage.mobile);

    final rawDob = storage.dob;
    if (rawDob.isNotEmpty) {
      _dobForApi = rawDob;
      final parts = rawDob.split('-');
      if (parts.length == 3) {
        _dobDisplay = '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    }
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime(1995);
    if (_dobForApi.isNotEmpty) {
      final p = _dobForApi.split('-');
      if (p.length == 3) {
        initial = DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _dobDisplay =
            '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
        _dobForApi =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        _dobError = null;
      });
    }
  }

  Future<void> _pickResume() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (mounted && result != null && result.files.single.path != null) {
        setState(() {
          _resumePath = result.files.single.path!;
          _resumeFileName = result.files.single.name;
          _resumeError = null;
        });
      }
    } catch (e) {
      // ignore picker cancel
    }
  }

  bool _validate() {
    String? firstError;
    setState(() {
      _nameError =
          _nameCtrl.text.trim().isEmpty ? 'full_name_required'.tr : null;
      _dobError = _dobForApi.isEmpty ? 'dob_required'.tr : null;
      _resumeError = _isUneducated
          ? null
          : (_resumePath.isEmpty && _ctrl.savedResumeUrl.value.isEmpty)
              ? 'resume_required'.tr
              : null;
      if (_nameError != null) firstError ??= 'name';
      if (_dobError != null) firstError ??= 'dob';
      if (_resumeError != null) firstError ??= 'resume';
    });
    if (firstError != null) {
      final map = <String, GlobalKey>{
        'name': _nameFieldKey,
        'dob': _dobFieldKey,
        'resume': _resumeFieldKey,
      };
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FormFocusHelper.goTo(
          key: map[firstError],
          focusNode: firstError == 'name' ? _nameFocus : null,
        );
      });
      return false;
    }
    return true;
  }

  void _submit() {
    if (!_validate()) return;
    _ctrl.applyForJob(
      fullName: _nameCtrl.text.trim(),
      mobile: _mobileCtrl.text.trim(),
      dob: _dobForApi,
      description: _descCtrl.text,
      resumePath: _resumePath,
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = Get.find<AppSettingsService>().secondaryColor;
    // adjustResize already shrinks the window above the keyboard ?
    // do not also pad by viewInsets.bottom (that creates the large gap).
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'apply_now'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  GestureDetector(
                    onTap: Get.back,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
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
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KeyedSubtree(
                      key: _nameFieldKey,
                      child: _ApplyField(
                        label: 'full_name'.tr,
                        hint: 'full_name'.tr,
                        controller: _nameCtrl,
                        focusNode: _nameFocus,
                        errorText: _nameError,
                        onChanged: (_) => setState(() => _nameError = null),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _ApplyMobileField(
                      label: 'mobile_number'.tr,
                      value: _mobileCtrl.text,
                    ),
                    const SizedBox(height: 16),

                    KeyedSubtree(
                      key: _dobFieldKey,
                      child: _DatePickerField(
                        label: 'date_of_birth'.tr,
                        value: _dobDisplay,
                        errorText: _dobError,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (!_isUneducated) ...[
                      KeyedSubtree(
                        key: _resumeFieldKey,
                        child: Obx(
                          () => _ResumePickerField(
                            label: 'upload_resume'.tr,
                            savedResumeUrl: _ctrl.savedResumeUrl.value,
                            pickedFileName: _resumeFileName,
                            errorText: _resumeError,
                            onPick: _pickResume,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    _ApplyField(
                      label: 'description_optional'.tr,
                      hint: 'write_hint'.tr,
                      controller: _descCtrl,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 24),

                    Obx(() {
                      final applying = _ctrl.isApplying.value;
                      final blocked = _ctrl.applicationBlockMessageKey != null;
                      final checkingResume = !_isUneducated &&
                          _resumePath.isEmpty &&
                          _ctrl.isLoadingResume.value &&
                          _ctrl.savedResumeUrl.value.isEmpty;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: applying || checkingResume || blocked ||
                                  _ctrl.isCheckingAvailability.value
                              ? null
                              : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: secondary.value,
                            foregroundColor: AppSettingsService
                                .to.textInverseColor.value,
                            disabledBackgroundColor:
                                secondary.value.withValues(alpha: 0.6),
                            disabledForegroundColor:
                                AppSettingsService.to.textInverseColor.value,
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: applying
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Text('submitting_application'.tr),
                                    ),
                                  ],
                                )
                              : Text(
                                  (blocked || _ctrl.isCheckingAvailability.value
                                      ? _ctrl.applicationActionLabelKey
                                      : checkingResume
                                          ? 'checking_saved_resume'
                                          : 'apply_now').tr,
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

class _ApplyField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final int maxLines;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _ApplyField({
    required this.label,
    required this.hint,
    required this.controller,
    this.focusNode,
    this.maxLines = 1,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          focusNode: focusNode,
          maxLines: maxLines,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 15, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 15, color: AppColors.textHint),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? Colors.red : AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: hasError ? Colors.red : AppColors.border,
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
          Text(
            errorText!,
            style: const TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ],
    );
  }
}

class _ApplyMobileField extends StatelessWidget {
  final String label;
  final String value;

  const _ApplyMobileField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const IndiaPhonePrefix(),
              Expanded(
                child: Text(
                  value.isEmpty ? 'mobile_hint'.tr : value,
                  style: TextStyle(
                    fontSize: 15,
                    color: value.isEmpty
                        ? AppColors.textHint
                        : AppColors.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final String value;
  final String? errorText;
  final VoidCallback onTap;

  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError ? Colors.red : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value.isEmpty ? 'dd/mm/yyyy' : value,
                  style: TextStyle(
                    fontSize: 15,
                    color:
                        value.isEmpty ? AppColors.textHint : AppColors.textDark,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ],
    );
  }
}

class _ResumePickerField extends StatelessWidget {
  final String label;
  final String savedResumeUrl;
  final String pickedFileName;
  final String? errorText;
  final VoidCallback onPick;

  const _ResumePickerField({
    required this.label,
    required this.savedResumeUrl,
    required this.pickedFileName,
    required this.onPick,
    this.errorText,
  });

  String get _savedFileName {
    if (savedResumeUrl.isEmpty) return '';
    final uri = Uri.tryParse(savedResumeUrl);
    final segments = uri?.pathSegments ?? [];
    return segments.isNotEmpty ? segments.last : 'resume.pdf';
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    final displayName = pickedFileName.isNotEmpty
        ? pickedFileName
        : (savedResumeUrl.isNotEmpty ? _savedFileName : '');
    final hasFile = displayName.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onPick,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError ? Colors.red : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 22,
                  color: hasFile ? AppColors.primary : AppColors.textGray,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hasFile ? displayName : 'tap_to_upload_resume'.tr,
                    style: TextStyle(
                      fontSize: 14,
                      color: hasFile ? AppColors.textDark : AppColors.textHint,
                      fontWeight: hasFile ? FontWeight.w500 : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  hasFile ? 'change'.tr : 'browse'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (savedResumeUrl.isNotEmpty && pickedFileName.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'resume_from_profile'.tr,
            style: const TextStyle(fontSize: 11, color: AppColors.textGray),
          ),
        ],
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ],
    );
  }
}
