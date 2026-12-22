import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../models/job_model.dart';
import '../models/job_shortlist_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class JobTitleWithPipelineCounts extends StatelessWidget {
  final Widget title;
  final int shortlistedCount;
  final int hiredCount;
  final JobShortlistState? shortlistState;
  final String? jobId;

  const JobTitleWithPipelineCounts({
    super.key,
    required this.title,
    required this.shortlistedCount,
    required this.hiredCount,
    this.shortlistState,
    this.jobId,
  });

  factory JobTitleWithPipelineCounts.fromJob(
    JobModel job, {
    required Widget title,
    JobShortlistState? shortlistState,
  }) {
    return JobTitleWithPipelineCounts(
      title: title,
      shortlistedCount: job.shortlistedCount,
      hiredCount: job.hiredCount,
      shortlistState: shortlistState,
      jobId: job.id,
    );
  }

  factory JobTitleWithPipelineCounts.fromMap(
    Map<String, dynamic> job, {
    required Widget title,
  }) {
    return JobTitleWithPipelineCounts(
      title: title,
      shortlistedCount: JobModel.shortlistedCountFromMap(job),
      hiredCount: JobModel.hiredCountFromMap(job),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = shortlistState;
    final id = jobId;
    if (state == null || id == null) {
      return _buildTitle(context, shortlistedCount);
    }
    return _CardShortlistCount(
      shortlists: state,
      jobId: id,
      listedCount: shortlistedCount,
      builder: (context, count) => _buildTitle(context, count),
    );
  }

  Widget _buildTitle(BuildContext context, int shortlisted) {
    if (shortlisted <= 0 && hiredCount <= 0) return title;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 6, child: title),
        SizedBox(width: 6.w),
        Flexible(
          flex: 5,
          child: Align(
            alignment: AlignmentDirectional.topEnd,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 4.w,
              runSpacing: 4.h,
              children: [
                if (shortlisted > 0)
                  _Chip(
                    label: TKeys.shortlistedCount.trParams({
                      'count': '$shortlisted',
                    }),
                    icon: Icons.bookmark_outline_rounded,
                    color: _shortlistedColor(isDark),
                  ),
                if (hiredCount > 0)
                  _Chip(
                    label: TKeys.hiredCount.trParams({'count': '$hiredCount'}),
                    icon: Icons.verified_outlined,
                    color: _hiredColor(isDark),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Color _shortlistedColor(bool isDark) =>
    isDark ? const Color(0xFFD2BCFF) : const Color(0xFF6544AB);

Color _hiredColor(bool isDark) =>
    isDark ? const Color(0xFF86E3C8) : const Color(0xFF086654);

/// Highlights candidate activity beneath a job's details on Provider Home.
class JobPipelineSummary extends StatelessWidget {
  final Map<String, dynamic> job;
  final JobShortlistState? shortlistState;
  final int? hiredCount;

  const JobPipelineSummary({
    super.key,
    required this.job,
    this.shortlistState,
    this.hiredCount,
  });

  @override
  Widget build(BuildContext context) {
    final listedCount = JobModel.shortlistedCountFromMap(job);
    final state = shortlistState;
    if (state == null) return _buildSummary(context, listedCount);

    return _CardShortlistCount(
      shortlists: state,
      jobId: (job['id'] ?? '').toString(),
      listedCount: listedCount,
      builder: _buildSummary,
    );
  }

  Widget _buildSummary(BuildContext context, int shortlisted) {
    final applied = JobModel.applicationsCountFromMap(job);
    final hired = hiredCount ?? JobModel.hiredCountFromMap(job);
    if (applied <= 0 && shortlisted <= 0 && hired <= 0) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appliedColor = isDark ? AppColors.secondaryLight : AppColors.secondary;
    final shortlistedColor = _shortlistedColor(isDark);
    final hiredColor = _hiredColor(isDark);
    final accent = hired > 0
        ? hiredColor
        : shortlisted > 0
        ? shortlistedColor
        : appliedColor;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 8.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            accent.withValues(alpha: 0.13),
            accent.withValues(alpha: 0.04),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Wrap(
        spacing: 6.w,
        runSpacing: 6.h,
        children: [
          if (applied > 0)
            _Chip(
              label: TKeys.appliedCount.trParams({'count': '$applied'}),
              icon: Icons.people_outline_rounded,
              color: appliedColor,
              prominent: true,
            ),
          if (shortlisted > 0)
            _Chip(
              label: TKeys.shortlistedCount.trParams({'count': '$shortlisted'}),
              icon: Icons.bookmark_outline_rounded,
              color: shortlistedColor,
              prominent: true,
            ),
          if (hired > 0)
            _Chip(
              label: TKeys.hiredCount.trParams({'count': '$hired'}),
              icon: Icons.verified_outlined,
              color: hiredColor,
              prominent: true,
            ),
        ],
      ),
    );
  }
}

class _CardShortlistCount extends StatefulWidget {
  const _CardShortlistCount({
    required this.shortlists,
    required this.jobId,
    required this.listedCount,
    required this.builder,
  });

  final JobShortlistState shortlists;
  final String jobId;
  final int listedCount;
  final Widget Function(BuildContext context, int count) builder;

  @override
  State<_CardShortlistCount> createState() => _CardShortlistCountState();
}

class _CardShortlistCountState extends State<_CardShortlistCount> {
  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  @override
  void didUpdateWidget(covariant _CardShortlistCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshCount();
  }

  void _refreshCount() {
    unawaited(
      widget.shortlists.refreshCardCount(widget.jobId, widget.listedCount),
    );
  }

  @override
  Widget build(BuildContext context) => Obx(
    () => widget.builder(
      context,
      widget.shortlists.countFor(widget.jobId, widget.listedCount),
    ),
  );
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool prominent;

  const _Chip({
    required this.label,
    required this.icon,
    required this.color,
    this.prominent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: prominent ? 9.w : 6.w,
        vertical: prominent ? 5.h : 4.h,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: prominent ? 14.sp : 12.sp, color: color),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: color,
                fontSize: prominent ? 11.sp : 10.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
