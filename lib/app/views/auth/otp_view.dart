import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';

import '../../controllers/otp_controller.dart';
import '../../services/app_settings_service.dart';
import '../../themes/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/auth_card.dart';
import '../../../core/session/account_type.dart';
import '../../../shared/auth/auth_role_tabs.dart';
import '../../../shared/auth/pending_otp_session.dart';

class OtpView extends GetView<OtpController> {
  const OtpView({super.key});

  @override
  Widget build(BuildContext context) {
    final secondary = Get.find<AppSettingsService>().secondaryColor;
    final size = MediaQuery.sizeOf(context);
    final h = size.height;
    final horizontal = size.width > 480 ? 40.0 : 24.0;
    final pinSize = ((size.width - horizontal * 2 - 28 - 36) / 4).clamp(52.0, 68.0);

    final defaultTheme = PinTheme(
      width: pinSize,
      height: pinSize,
      textStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1.2),
      ),
    );
    final focusedTheme = defaultTheme.copyDecorationWith(
      color: const Color(0xFFEBF3FF),
      border: Border.all(color: AppColors.primary, width: 1.8),
    );
    final submittedTheme = focusedTheme;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) controller.abandonPendingSession();
      },
      child: AuthBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          child: Column(
            children: [
              const AuthLogoHeader(),
              const AuthRoleTabs(selected: AccountType.user),
              Text(
                'verification'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: (h * 0.032).clamp(24.0, 28.0),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Obx(
                () => Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textGray,
                      height: 1.4,
                    ),
                    children: [
                      TextSpan(text: 'otp_sent_prefix'.tr),
                      TextSpan(
                        text: controller.maskedPhone.value,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              AuthCard(
                padding: const EdgeInsets.fromLTRB(14, 24, 14, 22),
                child: Column(
                  children: [
                    Obx(
                      () => Pinput(
                        key: ValueKey(controller.clearTrigger.value),
                        controller: controller.pinController,
                        focusNode: controller.pinFocus,
                        length: 4,
                        defaultPinTheme: defaultTheme,
                        focusedPinTheme: focusedTheme,
                        submittedPinTheme: submittedTheme,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        smsRetriever: controller.smsRetriever,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        showCursor: true,
                        cursor: Container(
                          width: 2,
                          height: 22,
                          color: AppColors.primary,
                        ),
                        onChanged: controller.onOtpCompleted,
                        onCompleted: (otp) {
                          controller.onOtpCompleted(otp);
                          PendingOtpSession.flush();
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Obx(() {
                      final err = controller.errorMessage.value;
                      if (err.isEmpty) return const SizedBox(height: 12);
                      return Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 10),
                        child: Text(
                          err,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }),
                    Obx(
                      () => AppButton(
                        text: controller.isRegister.value
                            ? 'continue'.tr
                            : 'log_in'.tr,
                        isLoading: controller.isLoading.value,
                        backgroundColor: secondary.value,
                        onPressed: controller.verify,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Obx(() {
                  final secs = controller.timerSeconds.value;
                  final m = (secs ~/ 60).toString().padLeft(2, '0');
                  final s = (secs % 60).toString().padLeft(2, '0');
                  final display = '$m:$s';
                  final loading = controller.isLoading.value;
                  final canResend = secs == 0 && !loading;
                  return GestureDetector(
                    onTap: canResend ? controller.resendOtp : null,
                    child: loading && secs == 0
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$display ',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textGray,
                                  ),
                                ),
                                TextSpan(
                                  text: 'resend_otp'.tr,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: canResend
                                        ? AppColors.primary
                                        : AppColors.textGray,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  );
                }),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
