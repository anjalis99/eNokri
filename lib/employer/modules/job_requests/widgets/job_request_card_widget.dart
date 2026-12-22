import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import '../../../../shared/card_status_row.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/user_requirement_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/premium_chip_widget.dart';
import '../../../widgets/status_chip_widget.dart';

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
    final details = (request.jobDetails ?? '').trim();
    final userName =
        (request.userName ?? '').trim().isNotEmpty
            ? request.userName!
            : TKeys.userFallback.tr;
    final accent = showStatusBadge
        ? Helpers.statusColor(status)
        : AppColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: showStatusBadge
              ? accent.withValues(alpha: 0.22)
              : AppColors.borderLight,
        ),
        // Lighter shadow keeps home/nearby list scrolling smooth on mid-range GPUs.
        boxShadow: compact ? null : AppColors.cardShadow,
      ),
      padding: EdgeInsets.all(compact ? 12 : 14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categoryLabel != null || showStatusBadge) ...[
            CardStatusRow(
              content: categoryLabel == null
                  ? const SizedBox.shrink()
                  : Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Text(
                      categoryLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondaryLight,
                        fontSize: 10.sp,
                        letterSpacing: 0.3,
                      ),
                    ),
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
            SizedBox(height: 10.h),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _UserAvatar(
                name: userName,
                photoUrl: request.profilePhoto,
                size: compact ? 40 : 48.w,
                compact: compact,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: isDetail ? null : 2,
                      overflow: isDetail ? null : TextOverflow.ellipsis,
                    ),
                    if (request.premiumBadge != null ||
                        (request.contactHidden && !isDetail)) ...[
                      SizedBox(height: 6.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        children: [
                          if (request.premiumBadge != null)
                            PremiumChip(label: request.premiumBadge),
                          if (request.contactHidden && !isDetail)
                            StatusChip(
                              status: 'not_available',
                              customLabel: request.availabilityTag ??
                                  TKeys.notAvailable.tr,
                            ),
                        ],
                      ),
                    ],
                    if (details.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(
                        details,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondaryLight,
                          height: 1.35,
                        ),
                        maxLines: isDetail ? null : (compact ? 2 : 3),
                        overflow: isDetail ? null : TextOverflow.ellipsis,
                      ),
                    ],
                    if (compact &&
                        (request.experienceLabel?.trim().isNotEmpty ?? false)) ...[
                      const SizedBox(height: 4),
                      Text(
                        request.experienceLabel!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondaryLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    // Date / location / call below name+status
                    if (dateText.isNotEmpty ||
                        locationText.isNotEmpty ||
                        request.contactDisplay.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Wrap(
                        spacing: 12.w,
                        runSpacing: 6.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (dateText.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 12.sp,
                                  color: AppColors.textHintLight,
                                ),
                                SizedBox(width: 4.w),
                                Flexible(
                                  child: Text(
                                    dateText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textHintLight,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (locationText.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 13.sp,
                                  color: AppColors.textHintLight,
                                ),
                                SizedBox(width: 3.w),
                                ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: 140.w),
                                  child: Text(
                                    locationText,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textHintLight,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          if (request.contactDisplay.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_outlined,
                                  size: 13.sp,
                                  color: AppColors.activeStatus,
                                ),
                                SizedBox(width: 3.w),
                                ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: 140.w),
                                  child: Text(
                                    request.contactDisplay,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.activeStatus,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;

  final double size;
  final bool compact;

  const _UserAvatar({
    required this.name,
    required this.size,
    required this.compact,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final initial = Helpers.initialsFromName(name);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: compact ? AppColors.secondary : null,
        gradient: compact
            ? null
            : const LinearGradient(
                colors: [Color(0xFF7B61FF), Color(0xFF3B8BFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(12.r),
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

    if (photoUrl == null || photoUrl!.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: CachedNetworkImage(
        imageUrl: photoUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}
