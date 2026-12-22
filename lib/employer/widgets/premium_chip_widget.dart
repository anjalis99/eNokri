import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Gold "Premium" pill with a crown, shown when `premium_badge` is set.
class PremiumChip extends StatelessWidget {
  final String? label;

  const PremiumChip({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final text =
        (label?.trim().isNotEmpty == true) ? label!.trim() : TKeys.premium.tr;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: AppColors.premiumGoldBg,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.premiumGold.withAlpha(110)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium,
            size: 13.sp,
            color: AppColors.premiumGold,
          ),
          SizedBox(width: 3.w),
          Text(
            text,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.premiumGold,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
