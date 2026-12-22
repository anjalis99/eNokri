import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../shared/card_status_row.dart';
import '../../jobs/widgets/job_card_elements.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/user_requirement_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/premium_chip_widget.dart';
import '../../../widgets/status_chip_widget.dart';
import '../../../widgets/recruitment_components.dart';

class JobRequestCardWidget extends StatelessWidget {
  final UserRequirementModel request;
  final bool isDetail;
  final bool compact;

  const JobRequestCardWidget({
    super.key,
    required this.request,
    this.isDetail = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final categoryLabel = request.categoryLabel.isNotEmpty
        ? request.categoryLabel.toUpperCase()
        : null;
    final status = request.normalizedStatus;
    final showStatusBadge =
        status == 'shortlisted' || status == 'hired' || status == 'rejected';
    final dateText = request.displayDate;
    final locationText = request.locationDisplay;
    final contactText = request.contactHidden
        ? (request.contactEmail ?? '').trim()
        : request.contactDisplay;
    final details = (request.jobDetails ?? '').trim();
    final userName = (request.userName ?? '').trim().isNotEmpty
        ? request.userName!
        : TKeys.userFallback.tr;
    final accent = showStatusBadge
        ? Helpers.statusColor(status)
        : AppColors.primary;

    return RecruitmentCard(
      borderColor: showStatusBadge
          ? accent.withValues(alpha: 0.24)
          : AppColors.borderLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categoryLabel != null || showStatusBadge) ...[
            CardStatusRow(
              sizeStatusToContent: true,
              content: categoryLabel == null
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: JobCardTag(label: categoryLabel),
                    ),
              status: showStatusBadge
                  ? StatusChip(
                      status: status,
                      icon: switch (status) {
                        'shortlisted' => Icons.bookmark_outline_rounded,
                        'hired' => Icons.verified_outlined,
                        _ => null,
                      },
                    )
                  : null,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecruitmentAvatar(
                photo: request.profilePhoto,
                initials: Helpers.initialsFromName(userName),
                size: compact ? 40 : 48,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: AppTextStyles.cardTitle,
                      maxLines: isDetail ? null : 2,
                      overflow: isDetail ? null : TextOverflow.ellipsis,
                    ),
                    if (request.premiumBadge != null ||
                        (request.contactHidden && !isDetail)) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (request.premiumBadge != null)
                            PremiumChip(label: request.premiumBadge),
                          if (request.contactHidden && !isDetail)
                            StatusChip(
                              status: 'not_available',
                              customLabel:
                                  request.availabilityTag ??
                                  TKeys.notAvailable.tr,
                            ),
                        ],
                      ),
                    ],
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        details,
                        style: AppTextStyles.cardSubtitle.copyWith(
                          color: AppColors.textSecondaryLight,
                          height: 1.35,
                        ),
                        maxLines: isDetail ? null : (compact ? 2 : 3),
                        overflow: isDetail ? null : TextOverflow.ellipsis,
                      ),
                    ],
                    if (compact &&
                        (request.experienceLabel?.trim().isNotEmpty ??
                            false)) ...[
                      const SizedBox(height: 6),
                      Text(
                        request.experienceLabel!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (dateText.isNotEmpty ||
              locationText.isNotEmpty ||
              contactText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                if (dateText.isNotEmpty)
                  RecruitmentMeta(
                    icon: Icons.calendar_today_outlined,
                    label: dateText,
                  ),
                if (locationText.isNotEmpty)
                  RecruitmentMeta(
                    icon: Icons.location_on_outlined,
                    label: locationText,
                  ),
                if (contactText.isNotEmpty)
                  RecruitmentMeta(
                    icon: Icons.phone_outlined,
                    label: contactText,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
