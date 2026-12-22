import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'common_button.dart';

class EmptyStateWidget extends StatelessWidget {
  final String message;
  final String? title;
  final IconData icon;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;

  const EmptyStateWidget({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.inbox_outlined,
    this.buttonLabel,
    this.onButtonPressed,
  });

  @override
  Widget build(BuildContext context) => _InlineState(
    title: title,
    message: message,
    icon: icon,
    iconColor: AppColors.primary,
    iconBackground: AppColors.primaryLight,
    buttonLabel: buttonLabel,
    onPressed: onButtonPressed,
  );
}

class AppErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AppErrorWidget({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => _InlineState(
    title: TKeys.oops.tr,
    message: message,
    icon: Icons.error_outline_rounded,
    iconColor: AppColors.error,
    iconBackground: AppColors.errorLight,
    buttonLabel: TKeys.retry.tr,
    onPressed: onRetry,
  );
}

/// Inline offline state. The app-wide overlay has its own entry point.
class NoInternetWidget extends StatelessWidget {
  final VoidCallback? onRetry;

  const NoInternetWidget({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) => _InlineState(
    title: TKeys.noInternetConnection.tr,
    message: TKeys.noInternetMsg.tr,
    icon: Icons.wifi_off_rounded,
    iconColor: AppColors.textHintLight,
    buttonLabel: TKeys.retry.tr,
    onPressed: onRetry,
  );
}

class _InlineState extends StatelessWidget {
  final String? title;
  final String message;
  final IconData icon;
  final Color iconColor;
  final Color? iconBackground;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  const _InlineState({
    required this.title,
    required this.message,
    required this.icon,
    required this.iconColor,
    this.iconBackground,
    this.buttonLabel,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 40, color: iconColor),
          ),
          const SizedBox(height: 20),
          if (title != null) ...[
            Text(
              title!,
              style: AppTextStyles.emptyStateTitle.copyWith(
                color: AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
          Text(
            message,
            style: AppTextStyles.emptyStateMessage.copyWith(
              color: AppColors.textSecondaryLight,
            ),
            textAlign: TextAlign.center,
          ),
          if (buttonLabel != null && onPressed != null) ...[
            const SizedBox(height: 24),
            AppButton(label: buttonLabel!, onPressed: onPressed, width: 220),
          ],
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: constraints.hasBoundedHeight
            ? SingleChildScrollView(primary: false, child: content)
            : content,
      ),
    );
  }
}
