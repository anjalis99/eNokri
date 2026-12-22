import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../constants/asset_constants.dart';
import '../localization/translation_keys.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'common_button.dart';

/// Full-screen blocker shown above the current route when offline.
/// Does not push a route — previous screen stays underneath.
class NoInternetScreen extends StatelessWidget {
  const NoInternetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = ConnectivityService.to;

    return Material(
      color: AppColors.screenBackground,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Illustration(),
              SizedBox(height: 28.h),
              Text(
                TKeys.noInternetConnection.tr,
                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.textPrimaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                TKeys.noInternetMsg.tr,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32.h),
              Obx(() {
                final checking = service.isChecking.value;
                return Column(
                  children: [
                    if (checking) ...[
                      SizedBox(
                        width: 28.w,
                        height: 28.w,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(height: 20.h),
                    ],
                    AppButton(
                      label: TKeys.retry.tr,
                      width: 180.w,
                      isLoading: checking,
                      onPressed: checking ? null : () => service.retry(),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AssetConstants.noInternet,
      width: 180.w,
      height: 180.w,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) {
        return Container(
          width: 140.w,
          height: 140.w,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.wifi_off_rounded,
            size: 72.sp,
            color: AppColors.primary,
          ),
        );
      },
    );
  }
}
