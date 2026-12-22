import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Gold "Premium" pill with a crown, shown when `premium_badge` is set.
class PremiumChip extends StatelessWidget {
  final String? label;

  const PremiumChip({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final text = (label?.trim().isNotEmpty == true)
        ? label!.trim()
        : TKeys.premium.tr;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.premiumGoldBg,
        borderRadius: BorderRadius.circular(AppSizes.statusRadius),
        border: Border.all(color: AppColors.premiumGold.withAlpha(110)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.workspace_premium,
            size: 13,
            color: AppColors.premiumGold,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: AppTextStyles.statusBadge.copyWith(
                color: AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
