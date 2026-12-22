import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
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
    final cancel = AppButton(
      label: cancelLabel ?? TKeys.cancel.tr,
      isOutlined: true,
      onPressed: onCancel ?? () => Navigator.of(context).pop(false),
    );
    final confirm = AppButton(
      label: confirmLabel ?? TKeys.ok.tr,
      backgroundColor: isDestructive ? AppColors.error : AppColors.primary,
      onPressed: onConfirm ?? () => Navigator.of(context).pop(true),
    );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppSizes.dialogRadius)),
      ),
      child: Semantics(
        namesRoute: true,
        label: title,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final placeSideBySide =
                    constraints.maxWidth >= 256 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 20;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: AppTextStyles.heading3),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (placeSideBySide)
                      Row(
                        children: [
                          Expanded(child: cancel),
                          const SizedBox(width: 8),
                          Expanded(child: confirm),
                        ],
                      )
                    else ...[
                      cancel,
                      const SizedBox(height: 8),
                      confirm,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
