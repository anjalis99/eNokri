import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';
import '../auth_controller.dart';
import '../../../constants/app_constants.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/app_logo_widget.dart';
import '../../../widgets/auth_screen_background.dart';
import '../../../widgets/common_button.dart';
import '../../../../core/session/account_type.dart';
import '../../../../shared/auth/auth_role_tabs.dart';
import '../../../../shared/auth/pending_otp_session.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final raw = ModalRoute.of(context)?.settings.arguments ?? Get.arguments;
    final args =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final pending = PendingOtpSession.read();
    if ((args['mobile']?.toString() ?? '').isEmpty &&
        pending != null &&
        pending.isEmployer) {
      args.addAll(pending.toEmployerArgs(EmployerAuthController.pendingOtpTag));
    }
    final controller =
        EmployerAuthController.findByTag(args['authTag'] as String?);
    final String mobile =
        (args['mobile'] as String?)?.trim().isNotEmpty == true
            ? args['mobile'] as String
            : controller.mobile;
    final bool isLogin = args['isLogin'] as bool? ?? controller.isLogin;
    final String maskedMobile = '+91 ${Helpers.maskMobile(mobile)}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        PendingOtpSession.clear();
        AppNavigator.back();
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: true,
        body: AuthScreenBackground(
          showBackgroundImage: false,
          showBottomWave: true,
          backgroundOpacity: 0,
          child: Builder(
            builder: (context) {
              final keyboardOpen =
                  MediaQuery.viewInsetsOf(context).bottom > 0;
              return LayoutBuilder(
                builder: (context, constraints) {
                  final pinSize =
                      (constraints.maxWidth / 5.5).clamp(44.0, 56.0);
                  final defaultTheme = PinTheme(
                    width: pinSize,
                    height: pinSize,
                    textStyle: AppTextStyles.heading2.copyWith(
                      color: AppColors.textPrimaryLight,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.r),
                      border:
                          Border.all(color: AppColors.borderLight, width: 1.5),
                      color: Colors.white,
                    ),
                  );
                  final focusedTheme = defaultTheme.copyDecorationWith(
                    borderRadius: BorderRadius.circular(10.r),
                    border:
                        Border.all(color: AppColors.secondary, width: 1.5),
                    color: AppColors.secondaryLight,
                  );
                  final submittedTheme = defaultTheme.copyDecorationWith(
                    borderRadius: BorderRadius.circular(10.r),
                    border:
                        Border.all(color: AppColors.secondary, width: 1.5),
                    color: AppColors.secondaryLight,
                  );

                  return Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            PendingOtpSession.clear();
                            AppNavigator.back();
                          },
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: keyboardOpen
                              ? const ClampingScrollPhysics()
                              : const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 56,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AppLogoSmall(width: 180),
                                SizedBox(height: 16.h),
                                const AuthRoleTabs(
                                  selected: AccountType.employer,
                                ),
                                Text(
                                  TKeys.verificationTitle.tr,
                                  style: AppTextStyles.heading1.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 6.h),
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    text:
                                        'Enter the ${AppConstants.otpLength}-digit code sent to ',
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondaryLight,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: maskedMobile,
                                        style:
                                            AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.secondary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 14.h),
                                AuthFormCard(
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        height: pinSize + 8,
                                        child: Center(
                                          child: Pinput(
                                            controller: controller.otpCtrl,
                                            length: AppConstants.otpLength,
                                            defaultPinTheme: defaultTheme,
                                            focusedPinTheme: focusedTheme,
                                            submittedPinTheme: submittedTheme,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            smsRetriever:
                                                controller.smsRetriever,
                                            autofillHints: const [
                                              AutofillHints.oneTimeCode,
                                            ],
                                            onChanged: controller.setOtpValue,
                                            onCompleted: controller.setOtpValue,
                                            showCursor: true,
                                            cursor: Container(
                                              width: 2,
                                              height: 22,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 8.h),
                                      Obx(() {
                                        final String err = controller.otpError;
                                        if (err.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: EdgeInsets.only(bottom: 12.h),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.error_outline_rounded,
                                                size: 16.sp,
                                                color: AppColors.error,
                                              ),
                                              SizedBox(width: 6.w),
                                              Expanded(
                                                child: Text(
                                                  err,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color: AppColors.error,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                      SizedBox(height: 8.h),
                                      Obx(() {
                                        final bool loading =
                                            controller.isLoading;
                                        return AppButton(
                                          label: isLogin
                                              ? TKeys.logIn.tr
                                              : TKeys.continueText.tr,
                                          isLoading: loading,
                                          borderRadius: 10,
                                          onPressed: () {
                                            FocusManager.instance.primaryFocus
                                                ?.unfocus();
                                            controller.verifyOtp();
                                          },
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 18.h),
                                Obx(() {
                                  final int seconds =
                                      controller.resendSeconds;
                                  final bool canResend = seconds == 0;
                                  final String timerText =
                                      controller.resendTimerText;
                                  return Center(
                                    child: GestureDetector(
                                      onTap: canResend
                                          ? controller.resendOtp
                                          : null,
                                      child: RichText(
                                        text: TextSpan(
                                          text: canResend
                                              ? ''
                                              : '$timerText  ',
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(
                                            color: AppColors.textHintLight,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: TKeys.resend.tr,
                                              style: AppTextStyles.bodyMedium
                                                  .copyWith(
                                                color: canResend
                                                    ? AppColors.secondary
                                                    : AppColors.textHintLight,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
