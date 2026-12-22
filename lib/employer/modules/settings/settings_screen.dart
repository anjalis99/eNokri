import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../shared/share_app.dart';
import 'settings_controller.dart';
import '../../constants/app_constants.dart';
import '../../routes/app_routes.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_back_button.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(TKeys.settings.tr, style: AppTextStyles.heading4),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          // Appearance / dark-mode toggle removed — app is light-mode only.

          // ── Language ────────────────────────────────────
          _sectionLabel(TKeys.language.tr, isDark),
          Obx(() {
            final lang = controller.langCtrl.locale.languageCode;
            return _buildCard(isDark, [
              _radioTile(
                isDark: isDark,
                title: TKeys.english.tr,
                value: 'en',
                groupValue: lang,
                onChanged: (_) =>
                    controller.langCtrl.changeLanguage('en', 'US'),
              ),
              _radioTile(
                isDark: isDark,
                title: TKeys.hindi.tr,
                value: 'hi',
                groupValue: lang,
                onChanged: (_) =>
                    controller.langCtrl.changeLanguage('hi', 'IN'),
              ),
            ]);
          }),
          SizedBox(height: 12.h),

          // ── Notifications ───────────────────────────────
          _sectionLabel(TKeys.notifications.tr, isDark),
          _buildCard(isDark, [
            Obx(() => _switchTile(
                  isDark: isDark,
                  icon: Icons.notifications_outlined,
                  title: TKeys.notifications.tr,
                  value: controller.notificationsEnabled,
                  onChanged: controller.toggleNotifications,
                )),
          ]),
          SizedBox(height: 12.h),

          // ── About ───────────────────────────────────────
          _sectionLabel(TKeys.about.tr, isDark),
          Obx(() => _buildCard(isDark, [
                _navTile(
                  isDark: isDark,
                  icon: Icons.share_outlined,
                  title: TKeys.shareApp.tr,
                  onTap: shareApp,
                ),
                _navTile(
                  isDark: isDark,
                  icon: Icons.info_outline_rounded,
                  title: TKeys.aboutUs.tr,
                  onTap: () => Get.toNamed(AppRoutes.about),
                ),
                if (controller.pagesLoading)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    child: Center(
                      child: SizedBox(
                        width: 24.w,
                        height: 24.w,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                else ...[
                  if (controller.hasPage('privacy_policy'))
                    _navTile(
                      isDark: isDark,
                      icon: Icons.privacy_tip_outlined,
                      title: TKeys.privacyPolicy.tr,
                      onTap: () => controller.openPage('privacy_policy'),
                    ),
                  if (controller.hasPage('terms_and_conditions'))
                    _navTile(
                      isDark: isDark,
                      icon: Icons.description_outlined,
                      title: TKeys.termsConditions.tr,
                      onTap: () =>
                          controller.openPage('terms_and_conditions'),
                    ),
                  if (controller.hasPage('employer_policy'))
                    _navTile(
                      isDark: isDark,
                      icon: Icons.business_center_outlined,
                      title: TKeys.employerPolicy.tr,
                      onTap: () => controller.openPage('employer_policy'),
                    ),
                ],
                _navTile(
                  isDark: isDark,
                  icon: Icons.info_outline_rounded,
                  title: TKeys.appVersion.tr,
                  onTap: null,
                  trailing: Text(
                    AppConstants.appVersion,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: isDark
                          ? AppColors.textHintDark
                          : AppColors.textHintLight,
                    ),
                  ),
                ),
              ])),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _sectionLabel(String label, bool isDark) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 4.h, 0, 8.h),
      child: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildCard(bool isDark, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(children: children),
    );
  }

  Widget _switchTile({
    required bool isDark,
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, size: 20.sp, color: AppColors.primary),
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        ),
      ),
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.primary,
      dense: true,
    );
  }

  Widget _radioTile({
    required bool isDark,
    required String title,
    required String value,
    required String groupValue,
    required ValueChanged<String?> onChanged,
  }) {
    return RadioListTile<String>(
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        ),
      ),
      value: value,
      groupValue: groupValue,
      onChanged: onChanged,
      activeColor: AppColors.primary,
      dense: true,
    );
  }

  Widget _navTile({
    required bool isDark,
    required IconData icon,
    required String title,
    required VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, size: 20.sp, color: AppColors.primary),
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(
          color: isDark
              ? AppColors.textPrimaryDark
              : AppColors.textPrimaryLight,
        ),
      ),
      trailing: trailing ??
          (onTap != null
              ? Icon(
                  Icons.chevron_right_rounded,
                  size: 18.sp,
                  color: isDark
                      ? AppColors.textHintDark
                      : AppColors.textHintLight,
                )
              : null),
      onTap: onTap,
      dense: true,
    );
  }
}
