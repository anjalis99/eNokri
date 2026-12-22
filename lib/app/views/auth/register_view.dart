import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../routes/app_pages.dart';
import '../../services/app_settings_service.dart';
import '../../themes/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/auth_card.dart';
import '../../../core/session/account_type.dart';
import '../../../shared/auth/auth_role_tabs.dart';

class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

  @override
  String? get tag => AuthController.registerTag;

  @override
  Widget build(BuildContext context) {
    final secondary = Get.find<AppSettingsService>().secondaryColor;
    return AuthBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const AuthLogoHeader(),
            const AuthRoleTabs(selected: AccountType.user),
            Text(
              'seeker_register_title'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'seeker_register_subtitle'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            AuthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    label: 'mobile_number'.tr,
                    hint: 'mobile_hint'.tr,
                    controller: controller.mobileCtrl,
                    onChanged: (v) => controller.phone.value = v,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    prefix: const IndiaPhonePrefix(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'otp_helper'.tr,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Obx(
                    () => AppButton(
                      text: 'get_otp'.tr,
                      isLoading: controller.isLoading.value,
                      backgroundColor: secondary.value,
                      onPressed: () => controller.sendRegistrationOtp(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'already_account'.tr,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textGray,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.offNamed(Routes.login),
                    child: Text(
                      'login_link'.tr,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
