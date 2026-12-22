import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../shared/card_status_row.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/job_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../../widgets/status_chip_widget.dart';
import 'job_card_elements.dart';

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
    return JobCardSurface(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardStatusRow(
              sizeStatusToContent: true,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JobTitleWithPipelineCounts.fromJob(
                    job,
                    title: Text(job.title, style: AppTextStyles.cardTitle),
                  ),
                  if (job.category != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      job.category!,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ],
              ),
              status: StatusChip(status: job.status),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                JobCardMeta(
                  icon: Icons.location_on_outlined,
                  label: job.location ?? TKeys.notAvailable.tr,
                ),
                JobCardMeta(
                  icon: Icons.work_outline_rounded,
                  label: job.jobTypeLabel,
                ),
                JobCardMeta(
                  icon: Icons.currency_rupee_rounded,
                  label: job.salaryDisplay,
                ),
                JobCardMeta(
                  icon: Icons.people_outline_rounded,
                  label: '${TKeys.openings.tr}: ${job.openings}',
                ),
              ],
            ),
            if (onEdit != null || onDelete != null || onDuplicate != null) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (job.createdAt != null)
                    Text(
                      Helpers.timeAgo(job.createdAt!),
                      style: AppTextStyles.bodySmall,
                    ),
                  if (onDuplicate != null)
                    JobCardAction(
                      icon: Icons.copy_outlined,
                      label: TKeys.duplicateJob.tr,
                      onPressed: onDuplicate!,
                    ),
                  if (onEdit != null)
                    JobCardAction(
                      icon: Icons.edit_outlined,
                      label: TKeys.editJob.tr,
                      onPressed: onEdit!,
                    ),
                  if (onDelete != null)
                    JobCardAction(
                      icon: Icons.delete_outline_rounded,
                      label: TKeys.deleteJob.tr,
                      onPressed: onDelete!,
                      accent: AppColors.error,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
