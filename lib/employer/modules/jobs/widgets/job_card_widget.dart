import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../shared/card_status_row.dart';
import '../../../models/job_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../../widgets/status_chip_widget.dart';

class JobCardWidget extends StatelessWidget {
  final JobModel job;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;
  final void Function(String status)? onStatusChange;

  const JobCardWidget({
    super.key,
    required this.job,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onDuplicate,
    this.onStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardStatusRow(
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JobTitleWithPipelineCounts.fromJob(
                    job,
                    title: Text(
                      job.title,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (job.category != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      job.category!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ],
              ),
              status: StatusChip(status: job.status),
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 12.w,
              runSpacing: 6.h,
              children: [
                _infoChip(Icons.location_on_outlined, job.location ?? 'N/A'),
                _infoChip(Icons.work_outline_rounded, job.jobTypeLabel),
                _infoChip(Icons.currency_rupee_rounded, job.salaryDisplay),
                _infoChip(Icons.people_outline_rounded,
                    '${job.openings} Openings'),
              ],
            ),
            if (onEdit != null || onDelete != null || onDuplicate != null) ...[
              Divider(height: 20.h),
              Row(
                children: [
                  if (job.createdAt != null)
                    Text(
                      Helpers.timeAgo(job.createdAt!),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textHintLight,
                      ),
                    ),
                  const Spacer(),
                  if (onDuplicate != null)
                    _actionBtn(
                        Icons.copy_outlined, 'Duplicate', onDuplicate!),
                  if (onEdit != null)
                    _actionBtn(Icons.edit_outlined, 'Edit', onEdit!),
                  if (onDelete != null)
                    _actionBtn(Icons.delete_outline_rounded, 'Delete',
                        onDelete!,
                        color: AppColors.error),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.sp, color: AppColors.textSecondaryLight),
        SizedBox(width: 3.w),
        Text(label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondaryLight,
            )),
      ],
    );
  }

  Widget _actionBtn(IconData icon, String tooltip, VoidCallback onTap,
      {Color? color}) {
    return IconButton(
      icon: Icon(icon,
          size: 18.sp, color: color ?? AppColors.textSecondaryLight),
      tooltip: tooltip,
      onPressed: onTap,
      splashRadius: 20,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
    );
  }
}
