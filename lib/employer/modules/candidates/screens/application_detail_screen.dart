import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/rejection_reason.dart';
import '../../../localization/translation_keys.dart';
import '../../../utils/candidate_availability.dart';
import '../../../utils/candidate_premium.dart';
import '../../../utils/helpers.dart';
import '../application_detail_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_back_button.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/premium_chip_widget.dart';
import '../../../widgets/status_chip_widget.dart';

class ApplicationDetailScreen extends StatefulWidget {
  const ApplicationDetailScreen({super.key});

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  late final ApplicationDetailController ctrl;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<ApplicationDetailController>()) {
      Get.delete<ApplicationDetailController>(force: true);
    }
    ctrl = Get.put(ApplicationDetailController());
  }

  @override
  void dispose() {
    if (Get.isRegistered<ApplicationDetailController>()) {
      Get.delete<ApplicationDetailController>(force: true);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(TKeys.candidateDetails.tr, style: AppTextStyles.heading4),
          centerTitle: true,
          actions: [
            Obx(
              () => IconButton(
                icon: Icon(
                  ctrl.isSaved.value
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                ),
                tooltip: (ctrl.isSaved.value
                    ? TKeys.unsaveCandidate
                    : TKeys.saveCandidate).tr,
                onPressed: ctrl.isSavingBookmark.value ? null : ctrl.toggleSave,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (ctrl.isError) {
                  return AppErrorWidget(
                    message: ctrl.errorMessage,
                    onRetry: ctrl.loadDetail,
                  );
                }
                final data = ctrl.appData.value;
                if (data == null) return const SizedBox.shrink();
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ProfileHeader(data: data),
                      SizedBox(height: 16.h),
                      _ApplicationInfoSection(data: data),
                      if (ctrl.userMessageText.isNotEmpty) ...[
                        SizedBox(height: 20.h),
                        _MessageSection(ctrl: ctrl),
                      ],
                      SizedBox(height: 20.h),
                      _SkillsSection(data: data),
                      SizedBox(height: 20.h),
                      _WorkExperienceSection(data: data),
                      SizedBox(height: 20.h),
                      _QualificationsSection(data: data),
                      SizedBox(height: 20.h),
                      if (!CandidateAvailability.isContactHidden(data)) ...[
                        _ResumeSection(
                          data: data,
                          onDownload: ctrl.downloadResume,
                          ctrl: ctrl,
                        ),
                        SizedBox(height: 8.h),
                      ],
                    ],
                  ),
                );
              }),
            ),
            _BottomActions(ctrl: ctrl),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Profile Header ──────────────────────────────────

String? _text(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

class _ProfileHeader extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ProfileHeader({required this.data});

  @override
  Widget build(BuildContext context) {
    final name =
        _text(data['full_name']) ?? _text(data['name']) ?? TKeys.unknown.tr;
    final photo = _text(data['profile_photo']);
    final location = _text(data['location']);
    final experienceRaw =
        _text(data['experience_label']) ?? _text(data['experience']);
    final experienceLabel =
        experienceRaw == null ? null : Helpers.experienceLabel(experienceRaw);
    final availabilityTag = CandidateAvailability.tag(data);
    final premiumBadge = CandidatePremium.badge(data);
    final mobile = availabilityTag != null
        ? null
        : _text(data['mobile_display']) ?? _text(data['mobile']);
    final jobTitle = _text(data['job_title']);
    final statusRaw =
        _text(data['status']) ?? _text(data['status_label']) ?? '';
    final statusLabel =
        statusRaw.isEmpty ? null : Helpers.statusLabel(statusRaw);
    final appliedAt = _text(data['applied_at_display']) ?? _text(data['application_date']);

    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'C';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 60.r,
              height: 60.r,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16.r),
              ),
              clipBehavior: Clip.antiAlias,
              child:
                  photo != null
                      ? CachedNetworkImage(
                        imageUrl: photo,
                        fit: BoxFit.cover,
                        errorWidget:
                            (_, __, ___) => Center(
                              child: Text(
                                initial,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                      )
                      : Center(
                        child: Text(
                          initial,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.heading3.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (premiumBadge != null) ...[
                    SizedBox(height: 4.h),
                    PremiumChip(label: premiumBadge),
                  ],
                  if (jobTitle != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      jobTitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                  if (appliedAt != null) ...[
                    SizedBox(height: 4.h),
                    Text(
                      TKeys.appliedOn.trParams({'date': appliedAt}),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textHintLight,
                      ),
                    ),
                  ],
                  if (availabilityTag != null) ...[
                    SizedBox(height: 6.h),
                    StatusChip(
                      status: 'not_available',
                      customLabel: availabilityTag,
                    ),
                  ],
                ],
              ),
            ),
            if (statusLabel != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  statusLabel,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        if (location != null) ...[
          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 14.sp,
                color: AppColors.textHintLight,
              ),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  location,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
        SizedBox(height: 10.h),
        Row(
          children: [
            if (mobile != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => launchUrl(Uri(scheme: 'tel', path: mobile)),
                child: Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: AppColors.activeStatusBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.phone_outlined,
                    size: 18.sp,
                    color: AppColors.activeStatus,
                  ),
                ),
              ),
            if (mobile != null) SizedBox(width: 10.w),
            if (experienceLabel != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.borderLight),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_outline_rounded,
                      size: 13.sp,
                      color: AppColors.textSecondaryLight,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      experienceLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────── Application Info ────────────────────────────────

class _ApplicationInfoSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ApplicationInfoSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final qualification = _text(data['qualification']);
    final courseName = _text(data['course_name']);
    final bio = _text(data['bio']);
    final applicationMessage = _text(data['application_message']);
    final candidateReason = candidateRejectionReasonFromJson(data);
    final rejectionReason = rejectionReasonFromJson(
      data,
      allowGenericReason: Helpers.resolveCandidateStatus(data) == 'rejected',
    );

    final rows = <Widget>[];

    if (qualification != null || courseName != null) {
      rows.add(
        _InfoTile(
          icon: Icons.school_outlined,
          label: TKeys.qualification.tr,
          value: [
            if (qualification != null) qualification,
            if (courseName != null) courseName,
          ].join(' • '),
        ),
      );
    }
    if (bio != null) {
      rows.add(_InfoTile(icon: Icons.person_outline_rounded, label: TKeys.bio.tr, value: bio));
    }
    if (applicationMessage != null) {
      rows.add(
        _InfoTile(
          icon: Icons.chat_bubble_outline_rounded,
          label: TKeys.applicationMessage.tr,
          value: applicationMessage,
        ),
      );
    }
    if (rejectionReason != null) {
      rows.add(
        _InfoTile(
          icon: Icons.cancel_outlined,
          label: TKeys.rejectionReason.tr,
          value: rejectionReason,
          valueColor: AppColors.error,
        ),
      );
    }
    if (candidateReason != null && candidateReason != rejectionReason) {
      rows.add(
        _InfoTile(
          icon: Icons.cancel_outlined,
          label: TKeys.candidateRejectionReason.tr,
          value: candidateReason,
          valueColor: AppColors.error,
        ),
      );
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: TKeys.applicationDetails.tr),
        SizedBox(height: 10.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 16.h, color: AppColors.borderLight),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.sp, color: AppColors.primary),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textHintLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: valueColor ?? AppColors.textPrimaryLight,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── Skills Section ──────────────────────────────────

class _SkillsSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _SkillsSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final skillTags =
        (data['skill_tags'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    final categories =
        (data['categories'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    // Case-insensitive unique (API often repeats category in skill_tags).
    final seen = <String>{};
    final allTags = <String>[];
    for (final tag in [...categories, ...skillTags]) {
      final key = tag.toLowerCase();
      if (seen.add(key)) allTags.add(tag);
    }
    if (allTags.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: TKeys.expertiseAndSkills.tr),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: allTags.map((tag) => _SkillChip(label: tag)).toList(),
        ),
      ],
    );
  }
}

class _SkillChip extends StatelessWidget {
  final String label;
  const _SkillChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(20.r),
        color: AppColors.secondaryLight.withOpacity(0.3),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.secondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ─────────────────────────── Work Experience ─────────────────────────────────

class _WorkExperienceSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _WorkExperienceSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final workExp = data['work_experience'] as Map<String, dynamic>?;
    final items =
        (workExp?['items'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        [];
    if (items.isEmpty) return const SizedBox.shrink();

    final sectionTitle = _text(workExp?['title']) ?? TKeys.workExperience.tr;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: sectionTitle),
        SizedBox(height: 12.h),
        ...items.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          final isLast = idx == items.length - 1;
          return _WorkExpItem(item: item, isLast: isLast);
        }),
      ],
    );
  }
}

class _WorkExpItem extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isLast;
  const _WorkExpItem({required this.item, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final jobTitle = _text(item['job_title']);
    final company = _text(item['company_name']);
    final isCurrent = item['is_current'] as bool? ?? false;
    final periodLabel =
        _text(item['period_label']) ?? _text(item['duration_label']);
    final responsibility = _text(item['responsibility']);

    if (jobTitle == null && company == null) return const SizedBox.shrink();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline
          SizedBox(
            width: 20.w,
            child: Column(
              children: [
                Container(
                  width: 10.r,
                  height: 10.r,
                  margin: EdgeInsets.only(top: 4.h),
                  decoration: BoxDecoration(
                    color:
                        isCurrent ? AppColors.primary : AppColors.borderLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          isCurrent
                              ? AppColors.primary
                              : AppColors.textHintLight,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: AppColors.borderLight,
                      margin: EdgeInsets.symmetric(vertical: 4.h),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          jobTitle ?? company ?? '',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (periodLabel != null)
                        Text(
                          periodLabel,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textHintLight,
                            fontSize: 10.sp,
                          ),
                        ),
                    ],
                  ),
                  if (company != null && jobTitle != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      company,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (responsibility != null) ...[
                    SizedBox(height: 6.h),
                    Text(
                      responsibility,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Qualifications ──────────────────────────────────

class _QualificationsSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _QualificationsSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final qualsRaw = data['qualifications'];
    final quals = qualsRaw is Map<String, dynamic>
        ? qualsRaw
        : qualsRaw is Map
            ? Map<String, dynamic>.from(qualsRaw)
            : null;
    final rawItems = (quals?['items'] as List<dynamic>?) ?? const [];
    final items = _uniqueQualItems(rawItems);
    if (items.isEmpty) return const SizedBox.shrink();

    final sectionTitle = _text(quals?['title']) ?? TKeys.requiredQualifications.tr;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: sectionTitle),
        SizedBox(height: 10.h),
        ...items.map((item) => _QualItem(item: item)),
      ],
    );
  }
}

/// Drop duplicate qualification/certification rows (same title).
List<Map<String, dynamic>> _uniqueQualItems(List<dynamic> rawItems) {
  final seen = <String>{};
  final result = <Map<String, dynamic>>[];
  for (final raw in rawItems) {
    if (raw is! Map) continue;
    final item = Map<String, dynamic>.from(raw);
    final title = _text(item['title']);
    if (title == null) continue;
    final key = title.toLowerCase();
    if (!seen.add(key)) continue;
    result.add(item);
  }
  return result;
}

class _QualItem extends StatelessWidget {
  final Map<String, dynamic> item;
  const _QualItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final type = item['type'] as String? ?? '';
    final title = _text(item['title']);
    if (title == null) return const SizedBox.shrink();

    final subtitle = _text(item['subtitle']);
    final meta = _text(item['meta']);
    final documentUrl = _text(item['document_url']);
    final isCertification =
        type == 'certification' || type == 'additional_certification';

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color:
            isCertification
                ? AppColors.secondaryLight.withOpacity(0.2)
                : const Color(0xFFFFF5EE),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color:
              isCertification
                  ? AppColors.secondary.withOpacity(0.2)
                  : AppColors.primary.withOpacity(0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryLight,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
                if (meta != null) ...[
                  SizedBox(height: 2.h),
                  Text(
                    meta,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textHintLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (documentUrl != null)
            GestureDetector(
              onTap: () => launchUrl(
                Uri.parse(documentUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: Icon(
                Icons.picture_as_pdf_outlined,
                size: 20.sp,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Resume Section ──────────────────────────────────

class _ResumeSection extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onDownload;
  final ApplicationDetailController ctrl;
  const _ResumeSection({
    required this.data,
    required this.onDownload,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    final resume = data['resume'] as Map<String, dynamic>?;
    if (resume == null) return const SizedBox.shrink();

    final fileName = resume['file_name'] as String? ?? 'Resume.pdf';
    final sizeLabel = resume['file_size_label'] as String? ?? '';
    final updatedLabel = resume['updated_label'] as String?;

    final resumeUrl = _text(resume['file_url']) ??
        _text(resume['url']) ??
        _text(resume['download_url']) ??
        _text(resume['path']);

    Future<void> openResume() async {
      if (resumeUrl == null || resumeUrl.isEmpty) {
        onDownload();
        return;
      }
      final uri = Uri.tryParse(resumeUrl);
      if (uri == null) {
        onDownload();
        return;
      }
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) onDownload();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: TKeys.resume.tr),
        SizedBox(height: 10.h),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          child: InkWell(
            onTap: openResume,
            borderRadius: BorderRadius.circular(12.r),
            child: Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // PDF icon — tappable with the card
                  Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: AppColors.error,
                      size: 24.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          style: AppTextStyles.labelLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          [
                            if (sizeLabel.isNotEmpty) sizeLabel,
                            TKeys.pdfDocument.tr,
                            if (updatedLabel != null && updatedLabel.isNotEmpty)
                              updatedLabel,
                          ].join(' • '),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textHintLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: onDownload,
                    child: Obx(() {
                      if (ctrl.isDownloading.value) {
                        return SizedBox(
                          width: 36.r,
                          height: 36.r,
                          child: Center(
                            child: SizedBox(
                              width: 18.r,
                              height: 18.r,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        );
                      }
                      return Container(
                        width: 36.r,
                        height: 36.r,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.borderLight),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Icon(
                          Icons.download_outlined,
                          size: 18.sp,
                          color: AppColors.textSecondaryLight,
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── Message Section ─────────────────────────────────

class _MessageSection extends StatelessWidget {
  final ApplicationDetailController ctrl;
  const _MessageSection({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          final employerText = ctrl.employerMessageText;
          final userText = ctrl.userMessageText;
          final showEmployer = employerText.isNotEmpty;
          final showUser = userText.isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(title: TKeys.messages.tr),
              SizedBox(height: 10.h),
              if (showEmployer || showUser)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      if (showEmployer)
                        _MessageBubble(
                          label: ctrl.employerMessageLabel,
                          text: employerText,
                          time: ctrl.employerMessageTime,
                          isEmployer: true,
                        ),
                      if (showEmployer && showUser) SizedBox(height: 10.h),
                      if (showUser)
                        _MessageBubble(
                          label: ctrl.userMessageLabel,
                          text: userText,
                          time: ctrl.userMessageTime,
                          isEmployer: false,
                        ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: EdgeInsets.only(bottom: 12.h),
                  child: Text(
                    TKeys.noMessagesYet.tr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textHintLight,
                    ),
                  ),
                ),
            ],
          );
        }),
        Obx(() {
          if (!ctrl.canSendMessage.value) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 14.h),
              _SectionTitle(title: TKeys.sendMessage.tr),
              SizedBox(height: 10.h),
              _MessageComposer(ctrl: ctrl),
            ],
          );
        }),
      ],
    );
  }
}

class _MessageComposer extends StatelessWidget {
  final ApplicationDetailController ctrl;
  const _MessageComposer({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 6.h, 6.w, 6.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: ctrl.messageCtrl,
              focusNode: ctrl.messageFocusNode,
              minLines: 1,
              maxLines: 4,
              style: AppTextStyles.bodyMedium,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText:
                    TKeys.messageToCandidateHint.tr,
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textHintLight,
                  fontSize: 13.sp,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8.w,
                  vertical: 10.h,
                ),
                isDense: true,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Obx(() {
            final sending = ctrl.isSendingMessage.value;
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: sending ? null : ctrl.sendMessage,
                borderRadius: BorderRadius.circular(24.r),
                child: Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color:
                        sending
                            ? AppColors.primary.withOpacity(0.5)
                            : AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child:
                      sending
                          ? SizedBox(
                            width: 18.r,
                            height: 18.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : Icon(
                            Icons.send_rounded,
                            size: 20.sp,
                            color: Colors.white,
                          ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String label;
  final String text;
  final String? time;
  final bool isEmployer;

  const _MessageBubble({
    required this.label,
    required this.text,
    this.time,
    required this.isEmployer,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isEmployer ? const Color(0xFFF0F4FF) : AppColors.primary;
    final borderColor =
        isEmployer
            ? AppColors.primary.withOpacity(0.18)
            : AppColors.primary;
    final titleColor = isEmployer ? AppColors.primary : Colors.white70;
    final textColor = isEmployer ? AppColors.textPrimaryLight : Colors.white;
    final timeColor = isEmployer ? AppColors.textHintLight : Colors.white70;

    return Align(
      alignment: isEmployer ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxWidth: 0.92.sw),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isEmployer
                      ? Icons.business_center_outlined
                      : Icons.person_outline_rounded,
                  size: 16.sp,
                  color: titleColor,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: titleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (time != null && time!.isNotEmpty)
                  Text(
                    time!,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: timeColor,
                      fontSize: 10.sp,
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                color: textColor,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Bottom Actions ──────────────────────────────────

class _BottomActions extends StatelessWidget {
  final ApplicationDetailController ctrl;
  const _BottomActions({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Read the detail observable even when a saved preview has no application.
      if (ctrl.isContactHidden || !ctrl.hasApplicationContext) {
        return const SizedBox.shrink();
      }

      final tab = ctrl.candidateTab;

      // Rejected tab: no action bar
      if (tab == 'rejected') return const SizedBox.shrink();

      // Determine left button label + callback based on tab
      String leftLabel;
      VoidCallback? leftAction;
      Color leftBg;
      Color leftFg;

      if (tab == 'applied') {
        leftLabel = TKeys.shortlist.tr;
        leftAction = ctrl.shortlist;
        leftBg = AppColors.primary;
        leftFg = Colors.white;
      } else if (tab == 'shortlisted' ||
          tab == 'under_review' ||
          tab == 'review') {
        leftLabel = TKeys.hire.tr;
        leftAction = ctrl.hire;
        leftBg = AppColors.primary;
        leftFg = Colors.white;
      } else {
        // hired / default — no action bar
        return const SizedBox.shrink();
      }

      final canReject = ctrl.canReject;

      return Container(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderLight)),
        ),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48.h,
                child: ElevatedButton(
                  onPressed: leftAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: leftBg,
                    disabledBackgroundColor: AppColors.borderLight,
                    foregroundColor: leftFg,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    leftLabel,
                    style: AppTextStyles.labelLarge.copyWith(
                      color:
                          leftAction != null ? leftFg : AppColors.textHintLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: SizedBox(
                height: 48.h,
                child: OutlinedButton(
                  onPressed: canReject ? ctrl.reject : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color:
                          canReject ? AppColors.primary : AppColors.borderLight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.reject.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color:
                          canReject
                              ? AppColors.primary
                              : AppColors.textHintLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ─────────────────────────── Shared Widgets ──────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.heading4.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimaryLight,
      ),
    );
  }
}
