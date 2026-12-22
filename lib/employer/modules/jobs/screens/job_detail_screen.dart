import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../shared/rejection_reason.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/job_model.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/employer_form_layout.dart';
import '../widgets/job_card_elements.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/candidate_availability.dart';
import '../../../utils/candidate_bookmark_identity.dart';
import '../../../utils/candidate_premium.dart';
import '../../../utils/helpers.dart';
import '../../../utils/scroll_helpers.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../../widgets/premium_chip_widget.dart';
import '../../../widgets/recruitment_components.dart';
import '../../../widgets/common_loader.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../../shared/card_status_row.dart';
import '../../../widgets/status_chip_widget.dart';
import '../job_detail_controller.dart';

// ─────────────────────────── Screen ──────────────────────────────────────────



class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late final JobDetailsController ctrl;

  @override
  void initState() {
    super.initState();
    Get.delete<JobDetailsController>(force: true);
    ctrl = Get.put(JobDetailsController());
  }

  @override
  void dispose() {
    Get.delete<JobDetailsController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.jobDetailsTitle.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: Obx(() {
        if (ctrl.isLoading && ctrl.jobData.value == null) {
          return ListView(
            padding: EdgeInsets.all(16.w),
            children: List.generate(
              4,
              (_) => Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: ShimmerLoader(height: 120, borderRadius: 12),
              ),
            ),
          );
        }
        if (ctrl.isError) {
          return AppErrorWidget(
            message: ctrl.errorMessage,
            onRetry: ctrl.loadJobDetails,
          );
        }
        if (ctrl.jobData.value == null) return const SizedBox.shrink();
        return RefreshIndicator(
          onRefresh: ctrl.loadJobDetails,
          color: AppColors.primary,
          child: JobContentWidth(child: _buildBody(ctrl.jobData.value!)),
        );
      }),
    );
  }

  Widget _buildBody(Map<String, dynamic> job) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (EmployerScroll.shouldLoadMore(n)) {
          ctrl.loadMore();
        }
        return false;
      },
      child: SingleChildScrollView(
        physics: EmployerScroll.physics,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.homeGutter,
          vertical: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _JobHeaderCard(
              job: job,
              onToggle: ctrl.toggleStatus,
              onDuplicate: ctrl.duplicateJob,
            ),
            SizedBox(height: 12.h),
            _SubmissionsBanner(job: job),
            SizedBox(height: 14.h),
            _DescriptionSection(job: job, ctrl: ctrl),
            SizedBox(height: 14.h),
            _QualificationsSection(job: job),
            SizedBox(height: 14.h),
            _SkillsSection(job: job),
            SizedBox(height: 14.h),
            _CandidatesSection(ctrl: ctrl),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Job Header Card ─────────────────────────────────

class _JobHeaderCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final VoidCallback onToggle;
  final VoidCallback onDuplicate;
  const _JobHeaderCard({
    required this.job,
    required this.onToggle,
    required this.onDuplicate,
  });

  static String _buildSalaryLabel(Map<String, dynamic> job) {
    final min = job['minimum_salary'] ?? job['salary_min'];
    final max = job['maximum_salary'] ?? job['salary_max'];
    if (min == null && max == null) return '';
    final minStr = _salaryAmountString(min);
    final maxStr = _salaryAmountString(max);
    if (minStr.isNotEmpty && maxStr.isNotEmpty) return '$minStr - $maxStr';
    return minStr.isNotEmpty ? minStr : maxStr;
  }

  static String _salaryAmountString(dynamic value) {
    if (value == null) return '';
    final parsed = double.tryParse(value.toString().replaceAll(',', ''));
    if (parsed != null) return parsed.round().toString();
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final postedBy = job['posted_by'] as Map<String, dynamic>? ?? {};
    final employerName = postedBy['name'] as String? ?? '';
    final companyLogo = postedBy['company_logo'] as String?;
    final jobTitle = job['title'] as String? ?? '';
    final postedAt =
        job['posted_at_display'] as String? ??
        job['display_date'] as String? ??
        '';
    final categoryTag = job['category_tag'] as String?;
    final categoryParent = job['category_name_parent'] as String?;
    final categoryLabel =
        ((categoryTag ?? categoryParent ?? '') as String).isNotEmpty
        ? (categoryTag ?? categoryParent)!.toUpperCase()
        : null;
    final location =
        job['location_display'] as String? ??
        job['job_location'] as String? ??
        '';
    final experienceLabel =
        job['experience_label'] as String? ??
        job['experience_required'] as String? ??
        '';
    final jobTypeLabel = job['job_type_label'] as String? ?? '';
    final isActive = JobModel.isActiveFromMap(job);
    final canToggle = JobModel.canToggleActiveStatusFromMap(job);
    final isClosed = JobModel.isPermanentlyClosedFromMap(job);
    final statusText = JobModel.postingStatusLabel(
      JobModel.postingStatusFromMap(job) ?? 'inactive',
    );
    final statusColor = isClosed
        ? AppColors.error
        : (isActive ? AppColors.activeStatus : AppColors.inactiveStatus);
    final canEdit = job['can_edit'] as bool? ?? true;
    final salaryLabel =
        job['salary_display'] as String? ??
        job['salary_label'] as String? ??
        job['salary_range'] as String? ??
        _buildSalaryLabel(job);
    final appliedText = JobModel.appliedDisplayFromMap(job);

    final supplementalStatus =
        job['status_dot_label'] as String? ??
        job['job_state_label'] as String? ??
        '';

    return JobCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardStatusRow(
            sizeStatusToContent: true,
            content: categoryLabel == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: JobCardTag(label: categoryLabel),
                  ),
            status: JobCardTag(label: statusText, accent: statusColor),
          ),
          if (!isClosed &&
              supplementalStatus.trim().isNotEmpty &&
              supplementalStatus.trim().toLowerCase() !=
                  statusText.trim().toLowerCase()) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: JobCardTag(label: supplementalStatus, accent: statusColor),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompanyLogo(logo: companyLogo, name: employerName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    JobTitleWithPipelineCounts.fromMap(
                      job,
                      title: Text(jobTitle, style: AppTextStyles.cardTitle),
                    ),
                    if (employerName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        employerName,
                        style: AppTextStyles.cardSubtitle.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              if (postedAt.isNotEmpty)
                JobCardMeta(
                  icon: Icons.calendar_today_outlined,
                  label: postedAt,
                ),
              if (location.isNotEmpty)
                JobCardMeta(icon: Icons.location_on_outlined, label: location),
              if (jobTypeLabel.isNotEmpty)
                JobCardMeta(
                  icon: Icons.work_outline_rounded,
                  label: jobTypeLabel,
                ),
              if (experienceLabel.isNotEmpty)
                JobCardMeta(
                  icon: Icons.timeline_rounded,
                  label: experienceLabel,
                ),
              if (salaryLabel.isNotEmpty)
                JobCardMeta(
                  icon: Icons.currency_rupee_rounded,
                  label: salaryLabel,
                ),
            ],
          ),
          const Divider(height: 24, color: AppColors.borderLight),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (canEdit)
                JobCardAction(
                  icon: Icons.edit_outlined,
                  label: TKeys.editJob.tr,
                  accent: AppColors.primaryDark,
                  onPressed: () =>
                      Get.toNamed(AppRoutes.editJob, arguments: job),
                ),
              JobCardAction(
                icon: Icons.copy_outlined,
                label: TKeys.duplicateJob.tr,
                onPressed: onDuplicate,
              ),
              if (canToggle)
                if (JobModel.isDraftFromMap(job))
                  TextButton(
                    onPressed: onToggle,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.secondary,
                      textStyle: AppTextStyles.buttonSmall,
                      minimumSize: const Size(0, AppSizes.touchTarget),
                    ),
                    child: Text(TKeys.activateJob.tr),
                  )
                else
                  JobStatusControl(
                    isActive: isActive,
                    label: TKeys.jobToggleHint.tr,
                    onToggle: onToggle,
                  ),
              JobCardMeta(
                icon: Icons.people_outline_rounded,
                label: appliedText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? logo;
  final String name;
  const _CompanyLogo({required this.logo, required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'C';
    final fallback = Container(
      width: 46.w,
      height: 46.w,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B61FF), Color(0xFF3B8BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10.r),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: 16.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (logo == null || logo!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: CachedNetworkImage(
        imageUrl: logo!,
        width: 46.w,
        height: 46.w,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}



// ─────────────────────────── Submissions Banner ───────────────────────────────

class _SubmissionsBanner extends StatelessWidget {
  final Map<String, dynamic> job;
  const _SubmissionsBanner({required this.job});

  @override
  Widget build(BuildContext context) {
    final label =
        job['candidates_applied_label'] as String? ??
        TKeys.appliedCount.trParams({
          'count':
              '${job['total_candidates'] ?? JobModel.applicationsCountFromMap(job)}',
        });
    return JobCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(TKeys.totalSubmissions.tr, style: AppTextStyles.bodySmall),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.heading3.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Description Section ─────────────────────────────

class _DescriptionSection extends StatelessWidget {
  final Map<String, dynamic> job;
  final JobDetailsController ctrl;
  const _DescriptionSection({required this.job, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final desc = job['description'] as String? ?? '';
    if (desc.isEmpty) return const SizedBox.shrink();
    final isLong = desc.length > 180;
    return _SectionCard(
      title: TKeys.jobDescriptionLabel.tr,
      child: Obx(() {
        final expanded = ctrl.isDescExpanded.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              expanded || !isLong ? desc : '${desc.substring(0, 180)}...',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryLight,
                height: 1.6,
              ),
            ),
            if (isLong) ...[
              SizedBox(height: 4.h),
              GestureDetector(
                onTap: () => ctrl.isDescExpanded.value = !expanded,
                child: Text(
                  expanded ? TKeys.readLess.tr : '...${TKeys.readMore.tr}',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

// ─────────────────────────── Qualifications Section ──────────────────────────

class _QualificationsSection extends StatelessWidget {
  final Map<String, dynamic> job;
  const _QualificationsSection({required this.job});

  @override
  Widget build(BuildContext context) {
    final raw =
        job['required_qualifications'] as List<dynamic>? ??
        job['qualifications'] as List<dynamic>? ??
        [];
    if (raw.isEmpty) return const SizedBox.shrink();
    return _SectionCard(
      title: TKeys.requiredQualifications.tr,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F4F8),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          children: raw.map((q) {
            final text =
                q is Map ? (q['name'] ?? q.toString()) : q.toString();
            return Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 2.h),
                    width: 18.r,
                    height: 18.r,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 11.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      text,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────── Skills Section ───────────────────────────────────

class _SkillsSection extends StatelessWidget {
  final Map<String, dynamic> job;
  const _SkillsSection({required this.job});

  @override
  Widget build(BuildContext context) {
    final skills =
        (job['required_skills'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    if (skills.isEmpty) return const SizedBox.shrink();
    return _SectionCard(
      title: TKeys.requiredSkills.tr,
      child: Wrap(
        spacing: 8.w,
        runSpacing: 8.h,
        children: skills.map((s) => _SkillChip(label: s)).toList(),
      ),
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
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(20.r),
        color: Colors.white,
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(color: AppColors.secondary),
      ),
    );
  }
}

// ─────────────────────────── Candidates Section ───────────────────────────────

class _CandidatesSection extends StatelessWidget {
  final JobDetailsController ctrl;
  const _CandidatesSection({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return RecruitmentCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    TKeys.candidatesAppliedSection.tr,
                    style: AppTextStyles.heading3,
                  ),
                ),
                _PremiumFirstToggle(ctrl: ctrl),
              ],
            ),
          ),
          _CandidateTabBar(ctrl: ctrl),
          Obx(() {
            if (ctrl.isLoading && ctrl.candidates.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(12),
                child: ShimmerLoader(height: 96, borderRadius: 12),
              );
            }
            if (ctrl.candidates.isEmpty && !ctrl.isLoadingMore.value) {
              return EmptyStateWidget(
                icon: Icons.person_search_outlined,
                message: TKeys.noCandidatesYet.tr,
              );
            }
            return Column(
              children: [
                ...ctrl.visibleCandidates.map(
                  (candidate) =>
                      _CandidateCard(candidate: candidate, ctrl: ctrl),
                ),
                if (ctrl.isLoadingMore.value)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: AppLoader(),
                  ),
              ],
            );
          }),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _CandidateTabBar extends StatelessWidget {
  final JobDetailsController ctrl;
  const _CandidateTabBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.candidateTabs.isEmpty) return const SizedBox.shrink();
      final selectedTab = ctrl.selectedTab.value;
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final tab in ctrl.candidateTabs)
              RecruitmentStagePill(
                label: (tab['count'] as int? ?? 0) > 0
                    ? '${tab['label'] ?? ''} (${tab['count']})'
                    : '${tab['label'] ?? ''}',
                selected: selectedTab == tab['key'],
                onTap: () => ctrl.switchTab(tab['key'] as String? ?? ''),
              ),
          ],
        ),
      );
    });
  }
}

class _PremiumFirstToggle extends StatelessWidget {
  final JobDetailsController ctrl;
  const _PremiumFirstToggle({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final active = ctrl.premiumFirst.value;
      if (!ctrl.candidates.any(CandidatePremium.isPremium)) {
        return const SizedBox.shrink();
      }
      return FilterChip(
        selected: active,
        onSelected: (_) => ctrl.togglePremiumFirst(),
        selectedColor: AppColors.premiumGoldBg,
        avatar: const Icon(
          Icons.workspace_premium,
          color: AppColors.premiumGold,
          size: 18,
        ),
        label: Text(TKeys.premiumFirst.tr, style: AppTextStyles.labelMedium),
      );
    });
  }
}

// ─────────────────────────── Candidate Card ───────────────────────────────────

class _CandidateCard extends StatelessWidget {
  final Map<String, dynamic> candidate;
  final JobDetailsController ctrl;
  const _CandidateCard({required this.candidate, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final name =
        candidate['full_name'] as String? ??
        candidate['name'] as String? ??
        TKeys.unknown.tr;
    final photo = candidate['profile_photo'] as String?;
    final qualification =
        candidate['qualification'] as String? ??
        candidate['course_name'] as String?;
    final experienceLabel = Helpers.experienceLabel(
      candidate['experience_label'] ?? candidate['experience'],
      years: candidate['experience_years'] ?? candidate['experience'],
    );
    final availabilityTag = CandidateAvailability.tag(candidate);
    final premiumBadge = CandidatePremium.badge(candidate);
    final contactHidden = availabilityTag != null;
    final phone = contactHidden
        ? null
        : candidate['phone'] as String? ?? candidate['mobile'] as String?;
    final appliedAt =
        candidate['applied_at'] as String? ?? candidate['saved_at'] as String?;
    final categories =
        (candidate['categories'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final skillTags =
        (candidate['skill_tags'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        (candidate['skills'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final allTags = [...categories, ...skillTags];
    final resume = contactHidden
        ? null
        : candidate['resume'] as Map<String, dynamic>?;
    final displayDate = _fmtDate(appliedAt);

    final appId = (candidate['application_id'] ?? candidate['id'] ?? '')
        .toString();
    final userId = candidateBookmarkUserId(candidate);
    final tab =
        (candidate['candidate_tab']?.toString().trim().isNotEmpty == true)
        ? candidate['candidate_tab'].toString()
        : ctrl.selectedTab.value;
    final statusKey = Helpers.resolveCandidateStatus(candidate, tab: tab);
    final candidateReason = candidateRejectionReasonFromJson(candidate);
    final rejectionReason =
        candidateReason ??
        (statusKey == 'rejected'
            ? ctrl.candidateRejectionReason(candidate)
            : null);
    // Always show Shortlist / Hired / Rejected on every My Jobs candidate tab.
    final showStatusBadge =
        statusKey == 'shortlisted' ||
        statusKey == 'hired' ||
        statusKey == 'rejected';
    final statusLabel = (candidate['status_label']?.toString() ?? '').trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: RecruitmentCard(
        onTap: () => Get.toNamed(
          AppRoutes.applicationDetail,
          arguments: {
            'jobId': ctrl.jobId,
            'applicationId': appId,
            'userId': userId,
            'preview': candidate,
            'fromSaved': false,
          },
        )?.then((_) => ctrl.loadJobDetails(isTabSwitch: true)),
        borderColor: showStatusBadge
            ? Helpers.statusColor(statusKey).withValues(alpha: 0.24)
            : AppColors.borderLight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardStatusRow(
              sizeStatusToContent: true,
              content: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RecruitmentAvatar(
                    photo: photo,
                    initials: Helpers.initialsFromName(name),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(name, style: AppTextStyles.cardTitle)),
                ],
              ),
              status: showStatusBadge
                  ? StatusChip(
                      status: statusKey,
                      customLabel: statusLabel.isNotEmpty ? statusLabel : null,
                    )
                  : null,
            ),
            if (premiumBadge != null || availabilityTag != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (premiumBadge != null) PremiumChip(label: premiumBadge),
                  if (availabilityTag != null)
                    StatusChip(
                      status: 'not_available',
                      customLabel: availabilityTag,
                    ),
                ],
              ),
            ],
            if ((qualification ?? '').isNotEmpty ||
                experienceLabel.isNotEmpty ||
                displayDate.isNotEmpty ||
                (phone ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (qualification != null && qualification.isNotEmpty)
                    RecruitmentMeta(
                      icon: Icons.school_outlined,
                      label: qualification,
                    ),
                  if (experienceLabel.isNotEmpty)
                    RecruitmentMeta(
                      icon: Icons.work_outline_rounded,
                      label: experienceLabel,
                    ),
                  if (displayDate.isNotEmpty)
                    RecruitmentMeta(
                      icon: Icons.calendar_today_outlined,
                      label: displayDate,
                    ),
                  if (phone != null && phone.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.touchTarget),
                        foregroundColor: AppColors.success,
                      ),
                      onPressed: () =>
                          launchUrl(Uri(scheme: 'tel', path: phone)),
                      icon: const Icon(Icons.phone_outlined, size: 18),
                      label: Text(TKeys.call.tr),
                    ),
                ],
              ),
            ],
            if (rejectionReason != null) ...[
              const SizedBox(height: 10),
              Text(
                (candidateReason == null
                        ? TKeys.rejectionReason
                        : TKeys.candidateRejectionReason)
                    .tr,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: 4),
              Text(rejectionReason, style: AppTextStyles.bodySmall),
            ],
            if (allTags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: allTags
                    .map((tag) => _MiniTagChip(label: tag))
                    .toList(),
              ),
            ],
            if (resume != null) ...[
              const SizedBox(height: 12),
              RecruitmentResumePreview(resume: resume),
            ],
            if (!contactHidden &&
                (tab == 'applied' ||
                    tab == 'shortlisted' ||
                    tab == 'under_review' ||
                    tab == 'review')) ...[
              const SizedBox(height: 12),
              RecruitmentActions(
                primaryLabel: tab == 'applied'
                    ? TKeys.shortlist.tr
                    : TKeys.hire.tr,
                onPrimary: tab == 'applied'
                    ? () => ctrl.shortlistCandidate(candidate)
                    : () => ctrl.hireCandidate(candidate),
                secondaryLabel: TKeys.reject.tr,
                onSecondary: () => ctrl.rejectCandidate(candidate),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _fmtDate(String? raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }
}

class _MiniTagChip extends StatelessWidget {
  final String label;
  const _MiniTagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderLight),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textSecondaryLight,
          fontSize: 10.sp,
        ),
      ),
    );
  }
}

// ─────────────────────────── Section Card ────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return JobCardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.heading3),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
