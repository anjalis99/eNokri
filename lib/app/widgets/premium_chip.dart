import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../themes/app_colors.dart';

/// Small gold "Premium" pill with a crown. [label] is `premium_badge`.
class PremiumChip extends StatelessWidget {
  final String? label;
  final bool compact;

  const PremiumChip({super.key, this.label, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final text = (label?.trim().isNotEmpty == true)
        ? label!.trim()
        : 'premium_badge_label'.tr;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.premiumGoldBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.premiumGold.withAlpha(140)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium,
            size: compact ? 12 : 14,
            color: AppColors.premiumGold,
          ),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              color: AppColors.premiumGoldDark,
            ),
          ),
        ],
      ),
    );
  }
}
