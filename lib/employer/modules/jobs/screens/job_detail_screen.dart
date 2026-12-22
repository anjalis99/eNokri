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
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/candidate_availability.dart';
import '../../../utils/candidate_bookmark_identity.dart';
import '../../../utils/candidate_premium.dart';
import '../../../utils/helpers.dart';
import '../../../utils/scroll_helpers.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../../widgets/premium_chip_widget.dart';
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
      appBar: _buildAppBar(),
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
          child: _buildBody(ctrl.jobData.value!),
        );
      }),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.screenBackground,
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 20.sp,
          color: Colors.black87,
        ),
        onPressed: () => AppNavigator.back(),
      ),
      title: Text(
        TKeys.jobDetailsTitle.tr,
        style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700),
      ),
      centerTitle: true,
      actions: [
        Obx(() {
          final job = ctrl.jobData.value;
          final isActive = job?['is_active'] as bool? ?? false;
          final isClosed = job != null &&
              JobModel.isPermanentlyClosedFromMap(job);
          final label = isClosed
              ? TKeys.jobClosed.tr
              : (job?['status_dot_label'] as String? ??
                  job?['job_state_label'] as String? ??
                  '');
          if (label.isEmpty) return const SizedBox.shrink();
          final chipColor = isClosed
              ? AppColors.error
              : isActive
                  ? AppColors.activeStatus
                  : AppColors.inactiveStatus;
          return Padding(
            padding: EdgeInsets.only(right: 14.w),
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.sp,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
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
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _JobHeaderCard(job: job, onToggle: ctrl.toggleStatus, onDuplicate: ctrl.duplicateJob),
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
  const _JobHeaderCard({required this.job, required this.onToggle, required this.onDuplicate});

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

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (categoryLabel != null)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    categoryLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondaryLight,
                      fontSize: 10.sp,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  statusText,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompanyLogo(logo: companyLogo, name: employerName),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    JobTitleWithPipelineCounts.fromMap(
                      job,
                      title: Text(
                        jobTitle,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (employerName.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        employerName,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (postedAt.isNotEmpty) ...[
            SizedBox(height: 8.h),
            _InfoRow(
              icon: Icons.calendar_today_outlined,
              label: postedAt,
              iconSize: 12.sp,
            ),
          ],
          if (location.isNotEmpty) ...[
            SizedBox(height: 4.h),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: location,
              iconSize: 13.sp,
            ),
          ],
          if (jobTypeLabel.isNotEmpty) ...[
            SizedBox(height: 4.h),
            _InfoRow(
              icon: Icons.work_outline_rounded,
              label: jobTypeLabel,
              iconSize: 13.sp,
            ),
          ],
          if (experienceLabel.isNotEmpty) ...[
            SizedBox(height: 4.h),
            _InfoRow(
              icon: Icons.timeline_rounded,
              label: experienceLabel,
              iconSize: 13.sp,
            ),
          ],
          if (salaryLabel.isNotEmpty) ...[
            SizedBox(height: 4.h),
            _InfoRow(
              icon: Icons.currency_rupee_rounded,
              label: salaryLabel,
              iconSize: 13.sp,
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: [
              if (canEdit)
                _DetailActionBox(
                  icon: Icons.edit_outlined,
                  color: AppColors.primary,
                  onTap: () => Get.toNamed(
                    AppRoutes.editJob,
                    arguments: job,
                  ),
                ),
              if (canEdit) SizedBox(width: 8.w),
              _DetailActionBox(
                icon: Icons.copy_outlined,
                color: AppColors.secondary,
                bg: AppColors.secondaryLight,
                onTap: onDuplicate,
              ),
              if (canToggle) ...[
                SizedBox(width: 8.w),
                if (JobModel.isDraftFromMap(job))
                  TextButton(
                    onPressed: onToggle,
                    child: Text(TKeys.activateJob.tr),
                  )
                else
                  _StatusToggle(isActive: isActive, onToggle: onToggle),
              ],
              const Spacer(),
              Icon(
                Icons.people_outline_rounded,
                size: 16.sp,
                color: AppColors.textSecondaryLight,
              ),
              SizedBox(width: 4.w),
              Text(
                appliedText,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailActionBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? bg;
  final VoidCallback onTap;

  const _DetailActionBox({
    required this.icon,
    required this.color,
    required this.onTap,
    this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 34.w,
        height: 34.w,
        decoration: BoxDecoration(
          color: bg ?? Colors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Icon(icon, size: 16.sp, color: color),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double iconSize;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: iconSize, color: AppColors.textHintLight),
        SizedBox(width: 4.w),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textHintLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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

class _StatusToggle extends StatelessWidget {
  final bool isActive;
  final VoidCallback onToggle;
  const _StatusToggle({required this.isActive, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 42.w,
        height: 24.h,
        decoration: BoxDecoration(
          color: isActive ? AppColors.activeStatus : AppColors.inactiveStatus,
          borderRadius: BorderRadius.circular(12.r),
        ),
        padding: EdgeInsets.all(2.w),
        alignment: isActive ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20.w,
          height: 20.w,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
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
          'count': '${job['total_candidates'] ?? JobModel.applicationsCountFromMap(job)}',
        });
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          Text(
            TKeys.totalSubmissions.tr.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: AppTextStyles.heading3.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    TKeys.candidatesAppliedSection.tr,
                    style: AppTextStyles.heading4.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _PremiumFirstToggle(ctrl: ctrl),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          _CandidateTabBar(ctrl: ctrl),
          SizedBox(height: 4.h),
          Obx(() {
            if (ctrl.isLoading && ctrl.candidates.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: ShimmerLoader(height: 96, borderRadius: 12),
              );
            }
            if (ctrl.candidates.isEmpty && !ctrl.isLoadingMore.value) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 32.h),
                child: EmptyStateWidget(
                  icon: Icons.person_search_outlined,
                  message: TKeys.noCandidatesYet.tr,
                ),
              );
            }
            return Column(
              children: [
                ...ctrl.visibleCandidates.map(
                  (c) => _CandidateCard(candidate: c, ctrl: ctrl),
                ),
                if (ctrl.isLoadingMore.value)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            );
          }),
          SizedBox(height: 6.h),
        ],
      ),
    );
  }
}

// Fix: Obx is now directly inside _CandidateTabBar — the callback accesses
// Rx variables (ctrl.candidateTabs, ctrl.selectedTab.value) directly,
// resolving the "improper use of GetX" warning.
class _CandidateTabBar extends StatelessWidget {
  final JobDetailsController ctrl;
  const _CandidateTabBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (ctrl.candidateTabs.isEmpty) return const SizedBox.shrink();
      final selectedTab = ctrl.selectedTab.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        child: Row(
          children: ctrl.candidateTabs.map((tab) {
              final key = tab['key'] as String? ?? '';
              final label = tab['label'] as String? ?? '';
              final count = tab['count'] as int? ?? 0;
              final isSelected = selectedTab == key;
              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: GestureDetector(
                  onTap: () => ctrl.switchTab(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 7.h,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isSelected ? AppColors.primary : Colors.transparent,
                      border: Border.all(
                        color:
                            isSelected
                                ? AppColors.primary
                                : AppColors.borderLight,
                      ),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                        count > 0 ? '$label ($count)' : label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color:
                            isSelected
                                ? Colors.white
                                : AppColors.textSecondaryLight,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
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
      return GestureDetector(
        onTap: ctrl.togglePremiumFirst,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: active ? AppColors.premiumGold : AppColors.premiumGoldBg,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.premiumGold.withAlpha(110)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.workspace_premium,
                size: 14.sp,
                color: active ? Colors.white : AppColors.premiumGold,
              ),
              SizedBox(width: 4.w),
              Text(
                TKeys.premiumFirst.tr,
                style: AppTextStyles.labelSmall.copyWith(
                  color: active ? Colors.white : AppColors.premiumGold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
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
        'Unknown';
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
    final resume =
        contactHidden ? null : candidate['resume'] as Map<String, dynamic>?;
    final displayDate = _fmtDate(appliedAt);

    final appId =
        (candidate['application_id'] ?? candidate['id'] ?? '').toString();
    final userId = candidateBookmarkUserId(candidate);
    final tab = (candidate['candidate_tab']?.toString().trim().isNotEmpty == true)
        ? candidate['candidate_tab'].toString()
        : ctrl.selectedTab.value;
    final statusKey = Helpers.resolveCandidateStatus(candidate, tab: tab);
    final candidateReason = candidateRejectionReasonFromJson(candidate);
    final rejectionReason = candidateReason ??
        (statusKey == 'rejected' ? ctrl.candidateRejectionReason(candidate) : null);
    // Always show Shortlist / Hired / Rejected on every My Jobs candidate tab.
    final showStatusBadge = statusKey == 'shortlisted' ||
        statusKey == 'hired' ||
        statusKey == 'rejected';
    final statusLabel = (candidate['status_label']?.toString() ?? '').trim();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 6.h),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: showStatusBadge
                  ? Helpers.statusColor(statusKey).withValues(alpha: 0.22)
                  : AppColors.borderLight,
            ),
            boxShadow: AppColors.cardShadowSoft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 24.r,
                    backgroundColor: const Color(0xFF1A2340),
                    backgroundImage:
                        (photo != null && photo.isNotEmpty)
                            ? NetworkImage(photo)
                            : null,
                    child: (photo == null || photo.isEmpty)
                        ? Icon(
                            Icons.person_outline_rounded,
                            size: 24.r,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CardStatusRow(
                          content: Text(
                            name,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryLight,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          status: showStatusBadge
                              ? StatusChip(
                                  status: statusKey,
                                  customLabel: statusLabel.isNotEmpty
                                      ? statusLabel
                                      : null,
                                )
                              : null,
                        ),
                        if (premiumBadge != null ||
                            availabilityTag != null) ...[
                          SizedBox(height: 6.h),
                          Wrap(
                            spacing: 6.w,
                            runSpacing: 4.h,
                            children: [
                              if (premiumBadge != null)
                                PremiumChip(label: premiumBadge),
                              if (availabilityTag != null)
                                StatusChip(
                                  status: 'not_available',
                                  customLabel: availabilityTag,
                                ),
                            ],
                          ),
                        ],
                        if (qualification != null &&
                            qualification.isNotEmpty) ...[
                          SizedBox(height: 6.h),
                          Text(
                            qualification,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (experienceLabel.isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          Text(
                            experienceLabel,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                        if (rejectionReason != null) ...[
                          SizedBox(height: 8.h),
                          Text(
                            (candidateReason == null
                                ? TKeys.rejectionReason
                                : TKeys.candidateRejectionReason).tr,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(rejectionReason, style: AppTextStyles.bodySmall),
                        ],
                        // Date + Call below name/status
                        if (displayDate.isNotEmpty ||
                            (phone != null && phone.isNotEmpty)) ...[
                          SizedBox(height: 10.h),
                          Row(
                            children: [
                              if (displayDate.isNotEmpty) ...[
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 13.sp,
                                  color: AppColors.textHintLight,
                                ),
                                SizedBox(width: 5.w),
                                Text(
                                  displayDate,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.textHintLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              if (phone != null && phone.isNotEmpty)
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => launchUrl(
                                    Uri(scheme: 'tel', path: phone),
                                  ),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 6.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.activeStatus,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.phone_rounded,
                                          size: 14.sp,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          TKeys.call.tr,
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (allTags.isNotEmpty) ...[
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children:
                      allTags.map((t) => _MiniTagChip(label: t)).toList(),
                ),
              ],
              if (resume != null) ...[
                SizedBox(height: 8.h),
                _ResumeCard(resume: resume),
              ],
              if (!contactHidden &&
                  (tab == 'applied' ||
                      tab == 'shortlisted' ||
                      tab == 'under_review' ||
                      tab == 'review')) ...[
                SizedBox(height: 12.h),
                if (tab == 'applied')
                  _CardButtonRow(
                    leftLabel: TKeys.shortlist.tr,
                    onLeft: () => ctrl.shortlistCandidate(candidate),
                    onRight: () => ctrl.rejectCandidate(candidate),
                  )
                else
                  _CardButtonRow(
                    leftLabel: TKeys.hire.tr,
                    onLeft: () => ctrl.hireCandidate(candidate),
                    onRight: () => ctrl.rejectCandidate(candidate),
                  ),
              ],
            ],
          ),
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

class _CardButtonRow extends StatelessWidget {
  final String leftLabel;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  const _CardButtonRow({
    required this.leftLabel,
    required this.onLeft,
    required this.onRight,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 36.h,
            child: ElevatedButton(
              onPressed: onLeft,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Text(
                leftLabel,
                style: AppTextStyles.labelMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: SizedBox(
            height: 36.h,
            child: OutlinedButton(
              onPressed: onRight,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Text(
                TKeys.reject.tr,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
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

class _ResumeCard extends StatelessWidget {
  final Map<String, dynamic> resume;
  const _ResumeCard({required this.resume});

  @override
  Widget build(BuildContext context) {
    final fileName =
        resume['name'] as String? ??
        resume['file_name'] as String? ??
        'Resume.pdf';
    final sizeLabel =
        resume['size_label'] as String? ?? resume['size'] as String? ?? '';
    final updatedAt = _fmtResDate(
      resume['updated_at'] as String? ?? resume['created_at'] as String?,
    );
    final subtitle = [
      if (sizeLabel.isNotEmpty) sizeLabel,
      if (updatedAt.isNotEmpty)
        TKeys.updatedPrefix.trParams({'date': updatedAt}),
    ].join(' • ');

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(
              color: const Color(0xFF1A56DB),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Center(
              child: Text(
                'PDF',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textHintLight,
                      fontSize: 10.sp,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmtResDate(String? raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw);
      const months = [
        'JAN',
        'FEB',
        'MAR',
        'APR',
        'MAY',
        'JUN',
        'JUL',
        'AUG',
        'SEP',
        'OCT',
        'NOV',
        'DEC',
      ];
      return '${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return '';
    }
  }
}

// ─────────────────────────── Section Card ────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: AppColors.cardShadow,
      ),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 10.h),
          child,
        ],
      ),
    );
  }
}
