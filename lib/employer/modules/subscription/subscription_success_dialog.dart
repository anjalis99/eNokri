import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/common_button.dart';

class SubscriptionSuccessDialog extends StatelessWidget {
  const SubscriptionSuccessDialog({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppSizes.dialogRadius)),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.successLight,
            child: Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TKeys.planPurchasedTitle.tr,
            style: AppTextStyles.heading3,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      content: Text(
        TKeys.planPurchasedMessage.tr,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondaryLight,
        ),
        textAlign: TextAlign.center,
      ),
      actions: [
        AppButton(
          label: TKeys.done.tr,
          backgroundColor: AppColors.primaryDark,
          onPressed: () {
            Navigator.of(context).pop();
            onDone();
          },
        ),
      ],
    );
  }
}
