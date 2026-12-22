import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/localization_controller.dart';
import '../../../core/session/session_manager.dart';
import '../../routes/app_pages.dart';
import '../../services/app_settings_service.dart';
import '../../themes/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/language_option_tile.dart';

class LanguageView extends GetView<LocalizationController> {
  const LanguageView({super.key});

  @override
  Widget build(BuildContext context) {
    final secondary = Get.find<AppSettingsService>().secondaryColor;
    final actionHeight = (MediaQuery.textScalerOf(context).scale(16) * 1.4 + 16)
        .clamp(54.0, double.infinity);
    return AuthBackground(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    children: [
                      const AuthLogoHeader(),
                      Text(
                        'select_language'.tr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'preferred_language'.tr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textGray,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 36),
                      Obx(
                        () => Column(
                          children: [
                            LanguageOptionTile(
                              language: controller.getLanguageName('en'),
                              flagEmoji: '🇬🇧',
                              isSelected:
                                  controller.currentLanguage.value == 'en',
                              onTap: () => controller.setLanguage('en'),
                            ),
                            const SizedBox(height: 16),
                            LanguageOptionTile(
                              language: controller.getLanguageName('hi'),
                              flagEmoji: '🇮🇳',
                              isSelected:
                                  controller.currentLanguage.value == 'hi',
                              onTap: () => controller.setLanguage('hi'),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Obx(
                        () => AppButton(
                          text: 'continue'.tr,
                          height: actionHeight,
                          backgroundColor: secondary.value,
                          onPressed: () {
                            SessionManager.setLanguageOnboarded();
                            Get.offAllNamed(Routes.welcome);
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
