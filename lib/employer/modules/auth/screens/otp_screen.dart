import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';
import '../auth_controller.dart';
import 'employer_auth_page.dart';
import '../../../theme/app_sizes.dart';
import '../../../constants/app_constants.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/auth_screen_background.dart';
import '../../../widgets/common_button.dart';
import '../../../../shared/auth/pending_otp_session.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final raw = ModalRoute.of(context)?.settings.arguments ?? Get.arguments;
    final args = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final pending = PendingOtpSession.read();
    if ((args['mobile']?.toString() ?? '').isEmpty &&
        pending != null &&
        pending.isEmployer) {
      args.addAll(pending.toEmployerArgs(EmployerAuthController.pendingOtpTag));
    }
    final controller = EmployerAuthController.findByTag(
      args['authTag'] as String?,
    );
    final String mobile = (args['mobile'] as String?)?.trim().isNotEmpty == true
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
      child: EmployerAuthPage(
        onBack: () {
          FocusManager.instance.primaryFocus?.unfocus();
          PendingOtpSession.clear();
          AppNavigator.back();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmployerAuthHeading(
              title: TKeys.verificationTitle.tr,
              subtitle: TKeys.verificationSubtitle.trParams({
                'len': '${AppConstants.otpLength}',
                'mobile': maskedMobile,
              }),
            ),
            AuthFormCard(
              child: Column(
                children: [
                  _OtpInput(controller: controller),
                  Obx(() {
                    final error = controller.otpError;
                    if (error.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: AppTextStyles.inputError.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  Obx(
                    () => AppButton(
                      label: isLogin ? TKeys.logIn.tr : TKeys.continueText.tr,
                      isLoading: controller.isLoading,
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        controller.verifyOtp();
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Obx(() {
              final canResend = controller.resendSeconds == 0;
              return TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  disabledForegroundColor: AppColors.textSecondaryLight,
                  textStyle: AppTextStyles.buttonSmall,
                ),
                onPressed: canResend ? controller.resendOtp : null,
                child: Text(
                  canResend
                      ? TKeys.resend.tr
                      : '${controller.resendTimerText}  ${TKeys.resend.tr}',
                  textAlign: TextAlign.center,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _OtpInput extends StatelessWidget {
  final EmployerAuthController controller;

  const _OtpInput({required this.controller});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const length = AppConstants.otpLength;
        const gap = 8.0;
        final width = ((constraints.maxWidth - (length - 1) * gap) / length)
            .clamp(0.0, 56.0);
        final scaledDigit = MediaQuery.textScalerOf(context).scale(20);
        final height = (scaledDigit * 1.4 + 12).clamp(48.0, double.infinity);
        final borderRadius = BorderRadius.circular(AppSizes.fieldRadius);
        final theme = PinTheme(
          width: width,
          height: height,
          textStyle: AppTextStyles.heading2.copyWith(
            color: AppColors.textPrimaryLight,
          ),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: AppColors.borderLight, width: 1.5),
            color: AppColors.cardLight,
          ),
        );
        final selected = theme.copyDecorationWith(
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.secondary, width: 1.5),
          color: AppColors.secondaryLight,
        );
        return Center(
          child: Pinput(
            controller: controller.otpCtrl,
            length: length,
            separatorBuilder: (_) => const SizedBox(width: gap),
            defaultPinTheme: theme,
            focusedPinTheme: selected,
            submittedPinTheme: selected,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            smsRetriever: controller.smsRetriever,
            autofillHints: const [AutofillHints.oneTimeCode],
            onChanged: controller.setOtpValue,
            onCompleted: controller.setOtpValue,
            showCursor: true,
            cursor: Container(width: 2, height: 22, color: AppColors.secondary),
          ),
        );
      },
    );
  }
}
