import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/share_app.dart';
import '../../constants/app_constants.dart';
import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_loader.dart';
import '../../widgets/employer_form_layout.dart';
import '../../widgets/employer_page_content.dart';
import 'settings_controller.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.settings.tr,
        const AppBackButton(),
      ),
      body: EmployerPageContent(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _sectionHeading(TKeys.language.tr),
            Obx(
              () => EmployerPanel(
                padding: EdgeInsets.zero,
                child: RadioGroup<String>(
                  groupValue: controller.langCtrl.locale.languageCode,
                  onChanged: (value) {
                    if (value == 'en') {
                      controller.langCtrl.changeLanguage('en', 'US');
                    }
                    if (value == 'hi') {
                      controller.langCtrl.changeLanguage('hi', 'IN');
                    }
                  },
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        title: Text(
                          TKeys.english.tr,
                          style: AppTextStyles.bodyMedium,
                        ),
                        value: 'en',
                        activeColor: AppColors.primary,
                      ),
                      const Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: AppColors.borderLight,
                      ),
                      RadioListTile<String>(
                        title: Text(
                          TKeys.hindi.tr,
                          style: AppTextStyles.bodyMedium,
                        ),
                        value: 'hi',
                        activeColor: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            EmployerPanel(
              padding: EdgeInsets.zero,
              child: Obx(
                () => SwitchListTile(
                  secondary: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.secondary,
                  ),
                  title: Text(
                    TKeys.notifications.tr,
                    style: AppTextStyles.bodyMedium,
                  ),
                  value: controller.notificationsEnabled,
                  onChanged: controller.toggleNotifications,
                  activeThumbColor: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionHeading(TKeys.about.tr),
            EmployerPanel(
              padding: EdgeInsets.zero,
              child: Obx(() {
                final rows = [
                  _link(Icons.share_outlined, TKeys.shareApp.tr, shareApp),
                  _link(
                    Icons.info_outline_rounded,
                    TKeys.aboutUs.tr,
                    () => Get.toNamed(AppRoutes.about),
                  ),
                  if (controller.pagesLoading)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: AppLoader(size: 22),
                    )
                  else ...[
                    if (controller.hasPage('privacy_policy'))
                      _link(
                        Icons.privacy_tip_outlined,
                        TKeys.privacyPolicy.tr,
                        () => controller.openPage('privacy_policy'),
                      ),
                    if (controller.hasPage('terms_and_conditions'))
                      _link(
                        Icons.description_outlined,
                        TKeys.termsConditions.tr,
                        () => controller.openPage('terms_and_conditions'),
                      ),
                    if (controller.hasPage('employer_policy'))
                      _link(
                        Icons.business_center_outlined,
                        TKeys.employerPolicy.tr,
                        () => controller.openPage('employer_policy'),
                      ),
                  ],
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.secondary,
                    ),
                    title: Text(
                      TKeys.appVersion.tr,
                      style: AppTextStyles.bodyMedium,
                    ),
                    subtitle: Text(
                      AppConstants.appVersion,
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ];
                return Column(
                  children: [
                    for (final (index, row) in rows.indexed) ...[
                      if (index > 0)
                        const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.borderLight,
                        ),
                      row,
                    ],
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      header: true,
      child: Text(title, style: AppTextStyles.heading4),
    ),
  );

  Widget _link(IconData icon, String title, VoidCallback onTap) => ListTile(
    leading: Icon(icon, color: AppColors.secondary),
    title: Text(title, style: AppTextStyles.bodyMedium),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
