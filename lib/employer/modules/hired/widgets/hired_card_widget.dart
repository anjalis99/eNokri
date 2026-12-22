import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import '../../../../shared/card_status_row.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/hired_employer_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/premium_chip_widget.dart';
import '../../../widgets/status_chip_widget.dart';

class HiredCardWidget extends StatelessWidget {
  final HiredEmployerModel item;
  final bool isDetail;

  const HiredCardWidget({
    super.key,
    required this.item,
    this.isDetail = false,
  });

  @override
  Widget build(BuildContext context) {
    // Rebuild labels when language changes.
    final _ = Localizations.localeOf(context).languageCode;

    final categoryLabel =
        item.categoryLabel.isNotEmpty ? item.categoryLabel.toUpperCase() : null;
    final dateText = item.displayDate;
    final locationText = item.locationDisplay;
    final detailsRaw = (item.jobDetails ?? '').trim();
    final details = detailsRaw.isEmpty
        ? ''
        : Helpers.preferenceValue(detailsRaw);
    final userName = (item.userName ?? '').trim().isNotEmpty
        ? item.userName!
        : TKeys.userFallback.tr;
    final statusRaw = (item.status ?? item.statusLabel ?? 'hired').trim();
    final statusKey = statusRaw.toLowerCase().contains('hire')
        ? 'hired'
        : statusRaw;
    final experienceRaw = (item.experienceLabel ?? '').trim();
    final experienceText = experienceRaw.isEmpty
        ? ''
        : Helpers.experienceLabel(experienceRaw);
    final accent = Helpers.statusColor(
      statusKey.isEmpty ? 'hired' : statusKey,
    );

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: AppColors.cardShadowSoft,
      ),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            status: StatusChip(status: statusKey.isEmpty ? 'hired' : statusKey),
          ),
          SizedBox(height: 10.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _UserAvatar(name: userName, photoUrl: item.profilePhoto),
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
                    if (item.premiumBadge != null ||
                        (item.contactHidden && !isDetail)) ...[
                      SizedBox(height: 6.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        children: [
                          if (item.premiumBadge != null)
                            PremiumChip(label: item.premiumBadge),
                          if (item.contactHidden && !isDetail)
                            StatusChip(
                              status: 'not_available',
                              customLabel: item.availabilityTag ??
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
                        maxLines: isDetail ? null : 3,
                        overflow: isDetail ? null : TextOverflow.ellipsis,
                      ),
                    ],
                    if (experienceText.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        experienceText,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    // Date / location / call below
                    if (dateText.isNotEmpty ||
                        locationText.isNotEmpty ||
                        item.contactDisplay.isNotEmpty) ...[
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
                          if (item.contactDisplay.isNotEmpty)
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
                                    item.contactDisplay,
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

  const _UserAvatar({required this.name, this.photoUrl});

  @override
  Widget build(BuildContext context) {
    final initial = Helpers.initialsFromName(name);
    final fallback = Container(
      width: 48.w,
      height: 48.w,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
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
        width: 48.w,
        height: 48.w,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}
