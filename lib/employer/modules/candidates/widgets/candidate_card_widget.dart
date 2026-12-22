import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/candidate_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/status_chip_widget.dart';
import '../../../widgets/recruitment_components.dart';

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
    final status = Helpers.resolveCandidateStatus({
      'status': candidate.status,
    }, tab: candidate.status);
    final showStatusBadge =
        status == 'shortlisted' || status == 'hired' || status == 'rejected';
    final accent = showStatusBadge
        ? Helpers.statusColor(status)
        : AppColors.primary;

    return RecruitmentCard(
      onTap: onTap,
      borderColor: showStatusBadge
          ? accent.withValues(alpha: 0.24)
          : AppColors.borderLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showStatusBadge) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: StatusChip(status: status),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecruitmentAvatar(
                photo: candidate.profilePhoto,
                initials: Helpers.initialsFromName(candidate.name),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(candidate.name, style: AppTextStyles.cardTitle),
                    if (candidate.currentRole != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        candidate.currentRole!,
                        style: AppTextStyles.cardSubtitle.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onSave != null)
                IconButton(
                  icon: Icon(
                    candidate.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 22,
                    color: AppColors.secondary,
                  ),
                  tooltip:
                      (candidate.isSaved
                              ? TKeys.unsaveCandidate
                              : TKeys.saveCandidate)
                          .tr,
                  onPressed: bookmarkBusy ? null : onSave,
                ),
            ],
          ),
          if (candidate.jobTitle != null || candidate.appliedAt != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if (candidate.jobTitle != null)
                  RecruitmentMeta(
                    icon: Icons.work_outline_rounded,
                    label: candidate.jobTitle!,
                  ),
                if (candidate.appliedAt != null)
                  RecruitmentMeta(
                    icon: Icons.calendar_today_outlined,
                    label: Helpers.timeAgo(candidate.appliedAt!),
                  ),
              ],
            ),
          ],
          if (onStatusChange != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final option in ['shortlisted', 'hired', 'rejected'])
                  RecruitmentStagePill(
                    label: Helpers.statusLabel(option),
                    selected: status == option,
                    onTap: () => onStatusChange!(option),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
