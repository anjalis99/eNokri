import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'common_button.dart';

class AppCommonDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final bool isDestructive;

  const AppCommonDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.onConfirm,
    this.onCancel,
    this.isDestructive = false,
  });

  static Future<bool?> show({
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
  }) {
    return showDialog<bool>(
      context: Get.context!,
      builder: (_) => AppCommonDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
        onConfirm: () => Get.back(result: true),
        onCancel: () => Get.back(result: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      contentPadding: EdgeInsets.all(24.w),
      title: Text(title, style: AppTextStyles.heading3),
      content: Text(
        message,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondaryLight,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: cancelLabel ?? TKeys.cancel.tr,
                fitLabel: true,
                isOutlined: true,
                onPressed: onCancel ?? () => Navigator.of(context).pop(false),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: AppButton(
                label: confirmLabel ?? TKeys.ok.tr,
                fitLabel: true,
                backgroundColor:
                    isDestructive ? AppColors.error : AppColors.primary,
                onPressed: onConfirm ?? () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
