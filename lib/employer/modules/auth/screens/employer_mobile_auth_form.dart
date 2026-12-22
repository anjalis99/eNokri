import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/form_focus_helper.dart';
import '../../../utils/validators.dart';
import '../../../widgets/auth_screen_background.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/common_text_field.dart';
import '../auth_controller.dart';
import 'employer_auth_page.dart';

class EmployerMobileAuthForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final EmployerAuthController controller;
  final String title;
  final String subtitle;
  final String accountPrompt;
  final String alternateAction;
  final VoidCallback onAlternate;
  final VoidCallback onRequestOtp;

  const EmployerMobileAuthForm({
    super.key,
    required this.formKey,
    required this.controller,
    required this.title,
    required this.subtitle,
    required this.accountPrompt,
    required this.alternateAction,
    required this.onAlternate,
    required this.onRequestOtp,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          EmployerAuthHeading(title: title, subtitle: subtitle),
          AuthFormCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  label: TKeys.mobileNumber.tr,
                  hint: '00000 00000',
                  controller: controller.mobileCtrl,
                  keyboardType: TextInputType.phone,
                  prefixIcon: const IndiaMobilePrefix(),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: Validators.mobile,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 8),
                Text(
                  TKeys.otpSentInfo.tr,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 12),
                _TermsRow(controller: controller),
                const SizedBox(height: 16),
                Obx(
                  () => AppButton(
                    label: TKeys.getOtp.tr,
                    isLoading: controller.isLoading,
                    onPressed: () {
                      if (FormFocusHelper.validateAndFocus(formKey)) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        onRequestOtp();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                accountPrompt,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  textStyle: AppTextStyles.buttonSmall,
                ),
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  onAlternate();
                },
                child: Text(alternateAction, textAlign: TextAlign.center),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TermsRow extends StatelessWidget {
  final EmployerAuthController controller;

  const _TermsRow({required this.controller});

  @override
  Widget build(BuildContext context) {
    final body = AppTextStyles.bodySmall.copyWith(
      color: AppColors.textSecondaryLight,
      height: 1.35,
    );
    final link = body.copyWith(
      color: AppColors.secondary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
    );
    return Obx(
      () => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: controller.termsAccepted,
            onChanged: controller.setTermsAccepted,
            activeColor: AppColors.primary,
            semanticLabel: TKeys.agreeTerms.tr.trim(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Wrap(
                spacing: 3,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        controller.setTermsAccepted(!controller.termsAccepted),
                    child: Text(TKeys.agreeTerms.tr.trim(), style: body),
                  ),
                  _legalLink(
                    TKeys.termsService.tr,
                    'terms_and_conditions',
                    link,
                  ),
                  Text(TKeys.andText.tr.trim(), style: body),
                  _legalLink(TKeys.privacyPolicy.tr, 'privacy_policy', link),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalLink(String label, String pageKey, TextStyle style) {
    void open() {
      FocusManager.instance.primaryFocus?.unfocus();
      controller.openLegalPage(pageKey: pageKey, pageTitle: label);
    }

    return Semantics(
      link: true,
      child: InkWell(
        onTap: open,
        child: Text(label, style: style),
      ),
    );
  }
}
