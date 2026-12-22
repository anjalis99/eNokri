import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../localization/translation_keys.dart';
import '../../../../shared/card_status_row.dart';
import '../../../models/candidate_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/status_chip_widget.dart';

class CandidateCardWidget extends StatelessWidget {
  final CandidateModel candidate;
  final VoidCallback? onTap;
  final void Function(String status)? onStatusChange;
  final VoidCallback? onSave;
  final bool bookmarkBusy;

  const CandidateCardWidget({
    super.key,
    required this.candidate,
    this.onTap,
    this.onStatusChange,
    this.onSave,
    this.bookmarkBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final status = Helpers.resolveCandidateStatus(
      {'status': candidate.status},
      tab: candidate.status,
    );
    final showStatusBadge = status == 'shortlisted' ||
        status == 'hired' ||
        status == 'rejected';
    final accent = showStatusBadge
        ? Helpers.statusColor(status)
        : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: showStatusBadge
                ? accent.withValues(alpha: 0.22)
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
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: candidate.profilePhoto != null
                      ? NetworkImage(candidate.profilePhoto!)
                      : null,
                  child: candidate.profilePhoto == null
                      ? Text(
                          Helpers.initialsFromName(candidate.name),
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardStatusRow(
                        content: Row(
                          children: [
                            Expanded(
                              child: Text(
                                candidate.name,
                                style: AppTextStyles.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (onSave != null)
                              IconButton(
                                icon: Icon(
                                  candidate.isSaved
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_outline_rounded,
                                  size: 18.sp,
                                ),
                                tooltip: (candidate.isSaved
                                    ? TKeys.unsaveCandidate
                                    : TKeys.saveCandidate).tr,
                                onPressed: bookmarkBusy ? null : onSave,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        status: showStatusBadge ? StatusChip(status: status) : null,
                      ),
                      if (candidate.currentRole != null) ...[
                        SizedBox(height: 4.h),
                        Text(
                          candidate.currentRole!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (candidate.jobTitle != null) ...[
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            Icon(
                              Icons.work_outline_rounded,
                              size: 13.sp,
                              color: AppColors.textSecondaryLight,
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                candidate.jobTitle!,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textSecondaryLight,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      // Date below name/status
                      if (candidate.appliedAt != null) ...[
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 12.sp,
                              color: AppColors.textHintLight,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              Helpers.timeAgo(candidate.appliedAt!),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textHintLight,
                                fontWeight: FontWeight.w600,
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
            if (onStatusChange != null) ...[
              SizedBox(height: 12.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['shortlisted', 'hired', 'rejected']
                      .map(
                        (s) => Padding(
                          padding: EdgeInsets.only(right: 6.w),
                          child: InkWell(
                            onTap: () {
                              onStatusChange!(s);
                            },
                            borderRadius: BorderRadius.circular(20.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: StatusChip.usesSolidStyle(s)
                                    ? Helpers.statusColor(s)
                                    : Helpers.statusBgColor(s),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                Helpers.statusLabel(s),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: StatusChip.usesSolidStyle(s)
                                      ? Colors.white
                                      : Helpers.statusColor(s),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.sp,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
