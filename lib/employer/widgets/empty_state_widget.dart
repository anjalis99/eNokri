import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36.sp, color: AppColors.primary),
              ),
              SizedBox(height: 16.h),
              if (title != null) ...[
                Text(
                  title!,
                  style: AppTextStyles.heading3,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6.h),
              ],
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              if (buttonLabel != null && onButtonPressed != null) ...[
                SizedBox(height: 20.h),
                AppButton(
                  label: buttonLabel!,
                  onPressed: onButtonPressed,
                  width: 200.w,
                ),
              ],
            ],
          ),
        );

        // Tight parents (tabs / nested scroll) used to overflow the Column.
        if (constraints.maxHeight.isFinite && constraints.maxHeight < 280) {
          return Center(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: content,
            ),
          );
        }

        return Center(child: content);
      },
    );
  }
}

class AppErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AppErrorWidget({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 36.sp,
                  color: AppColors.error,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                TKeys.oops.tr,
                style: AppTextStyles.heading3,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.h),
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                SizedBox(height: 20.h),
                AppButton(
                  label: TKeys.retry.tr,
                  onPressed: onRetry,
                  width: 160.w,
                ),
              ],
            ],
          ),
        );

        if (constraints.maxHeight.isFinite && constraints.maxHeight < 280) {
          return Center(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: content,
            ),
          );
        }

        return Center(child: content);
      },
    );
  }
}

/// Inline empty-state variant. Global overlay uses [NoInternetScreen].
class NoInternetWidget extends StatelessWidget {
  final VoidCallback? onRetry;

  const NoInternetWidget({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 56.sp,
                color: AppColors.textHintLight,
              ),
              SizedBox(height: 16.h),
              Text(
                TKeys.noInternetConnection.tr,
                style: AppTextStyles.heading3,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.h),
              Text(
                TKeys.noInternetMsg.tr,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                SizedBox(height: 20.h),
                AppButton(
                  label: TKeys.retry.tr,
                  onPressed: onRetry,
                  width: 160.w,
                ),
              ],
            ],
          ),
        );

        if (constraints.maxHeight.isFinite && constraints.maxHeight < 280) {
          return Center(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: content,
            ),
          );
        }

        return Center(child: content);
      },
    );
  }
}
