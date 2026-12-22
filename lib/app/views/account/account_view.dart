import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/share_app.dart';
import '../../controllers/account_controller.dart';
import '../../controllers/localization_controller.dart';
import '../../data/user_storage.dart';
import '../../routes/app_pages.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../widgets/account_menu_tile.dart';
import '../../widgets/language_option_tile.dart';
import '../../widgets/premium_chip.dart';
import '../../widgets/premium_profile_card.dart';

class AccountView extends GetView<AccountController> {
  final bool embedded;

  const AccountView({super.key, this.embedded = false});

  static const Color _availableGreen = Color(0xFF2E9B5C);
  static const Color _unavailableRed = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Obx(() {
            final isUneducated =
                controller.userType.value.toLowerCase() == 'uneducated';
            final isFresher =
                controller.experienceLevel.value.toLowerCase() == 'fresher' ||
                    UserStorage().isFresher;

            return RefreshIndicator(
              onRefresh: controller.refreshProfile,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  _buildProfileHeader(context),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildProfileRefreshFeedback(),
                        _buildAvailabilityCard(),
                        const SizedBox(height: 10),
                        Obx(
                          () => PremiumProfileCard(
                            isPremium: controller.isPremium.value,
                            planName: controller.premiumPlanName.value,
                            expiresAt: controller.premiumExpiresAt.value,
                            onTap: () => _openAccountRoute(Routes.premiumPlans),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          margin: EdgeInsets.zero,
                          color: Colors.white,
                          elevation: 1,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Column(
                            children: [
                              AccountMenuTile(
                                grouped: true,
                                icon: Icons.person_outline,
                                title: 'personal_information_menu'.tr,
                                iconColor: AppColors.primary,
                                onTap: () => _openAccountRoute(Routes.personalInfo),
                              ),
                              AccountMenuTile(
                                grouped: true,
                                icon: Icons.diamond_outlined,
                                title: 'premium_my_plan_menu'.tr,
                                iconColor: AppColors.premiumGold,
                                onTap: () => _openAccountRoute(Routes.premiumPlans),
                              ),
                              AccountMenuTile(
                                grouped: true,
                                icon: Icons.assignment_outlined,
                                title: 'my_job_requests_menu'.tr,
                                iconColor: AppColors.orange,
                                onTap: () => _openAccountRoute(Routes.myJobRequests),
                              ),
                              if (!isUneducated)
                                AccountMenuTile(
                                  grouped: true,
                                  icon: Icons.work_history_outlined,
                                  title: 'job_preferences_menu'.tr,
                                  iconColor: const Color(0xFF7B5EA7),
                                  onTap: () => _openAccountRoute(Routes.jobPreferences),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (!isUneducated) ...[
                          if (!isFresher) ...[
                            AccountMenuTile(
                              icon: Icons.workspace_premium_outlined,
                              title: 'work_experience_menu'.tr,
                              iconColor: const Color(0xFF2E9B5C),
                              onTap: () => _openAccountRoute(Routes.workExperience),
                            ),
                            const SizedBox(height: 12),
                          ],
                          AccountMenuTile(
                            icon: Icons.school_outlined,
                            title: 'education_menu'.tr,
                            iconColor: const Color(0xFF1A8A9D),
                            onTap: () => _openAccountRoute(Routes.education),
                          ),
                          const SizedBox(height: 12),
                          AccountMenuTile(
                            icon: Icons.hub_outlined,
                            title: 'skills_menu'.tr,
                            iconColor: const Color(0xFFD97706),
                            onTap: () => _openAccountRoute(Routes.skills),
                          ),
                          const SizedBox(height: 12),
                        ],
                        AccountMenuTile(
                          icon: Icons.translate,
                          title: 'language_menu'.tr,
                          iconColor: AppColors.primary,
                          onTap: () => _showLanguageSheet(),
                        ),
                        const SizedBox(height: 12),
                        AccountMenuTile(
                          icon: Icons.share_outlined,
                          title: 'share_app'.tr,
                          iconColor: AppColors.orange,
                          showArrow: false,
                          onTap: shareApp,
                        ),
                        const SizedBox(height: 28),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'support_section'.tr,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textGray,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        AccountMenuTile(
                          icon: Icons.shield_outlined,
                          title: 'privacy_policy_menu'.tr,
                          iconColor: AppColors.primary,
                          onTap: () => Get.toNamed(
                            Routes.privacyPolicy,
                            arguments: {'type': 'privacy_policy'},
                          ),
                        ),
                        const SizedBox(height: 12),
                        AccountMenuTile(
                          icon: Icons.gavel_outlined,
                          title: 'terms_conditions_menu'.tr,
                          iconColor: const Color(0xFF5B6B8C),
                          onTap: () => Get.toNamed(
                            Routes.termsConditions,
                            arguments: {'type': 'terms_and_conditions'},
                          ),
                        ),
                        const SizedBox(height: 12),
                        AccountMenuTile(
                          icon: Icons.help_outline_rounded,
                          title: 'faq_menu'.tr,
                          iconColor: const Color(0xFF2E9B5C),
                          onTap: () => Get.toNamed(Routes.faq),
                        ),
                        const SizedBox(height: 12),
                        AccountMenuTile(
                          icon: Icons.info_outline_rounded,
                          title: 'about_us_menu'.tr,
                          iconColor: AppColors.orange,
                          onTap: () => Get.toNamed(
                            Routes.aboutUs,
                            arguments: {'type': 'about_us'},
                          ),
                        ),
                        const SizedBox(height: 12),
                        AccountMenuTile(
                          icon: Icons.delete_outline_rounded,
                          title: 'delete_account_menu'.tr,
                          iconColor: const Color(0xFFE53935),
                          showArrow: false,
                          onTap: controller.deleteAccount,
                        ),
                        const SizedBox(height: 20),
                        // Logout: make full row/tile clickable.
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: controller.logout,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.power_settings_new,
                                      color: AppColors.orange,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'log_out'.tr,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.orange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
    return embedded
        ? ColoredBox(color: const Color(0xFFFAF8F5), child: content)
        : Scaffold(backgroundColor: const Color(0xFFFAF8F5), body: content);
  }

  Future<void> _openAccountRoute(String route) async {
    final account = controller;
    await Get.toNamed(route);
    if (!account.isClosed) account.refreshFromStorage();
  }

  Widget _buildProfileHeader(BuildContext context) {
    const blue = Color(0xFF0B4F96);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.fromLTRB(16, embedded ? 18 : 6, 16, 20),
      decoration: const BoxDecoration(
        color: blue,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!embedded)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                color: Colors.white,
                icon: const BackButtonIcon(),
                onPressed: AppUtils.safeBack,
              ),
            ),
          Obx(() {
            final name = controller.name.value.trim();
            final phone = controller.phone.value.trim();
            final photo = controller.profilePhoto.value.trim();
            final badge = controller.premiumBadge.value;
            final nameParts = name.split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
            final initials = nameParts.take(2).map((part) => part.characters.first.toUpperCase()).join();
            final fallback = Center(
              child: initials.isEmpty
                  ? const Icon(Icons.person_outline, size: 30, color: blue)
                  : Text(
                      initials,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        color: blue,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            );
            return Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFF8A3D), width: 2),
                  ),
                  child: photo.isEmpty
                      ? fallback
                      : Image.network(
                          photo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        ),
                ),
                const SizedBox(height: 8),
                if (name.isNotEmpty)
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 2),
                if (phone.isNotEmpty || !controller.isProfileLoading.value)
                  Text(
                    phone.isNotEmpty ? phone : 'not_provided'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                if (badge != null) ...[
                  const SizedBox(height: 6),
                  PremiumChip(label: badge),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProfileRefreshFeedback() {
    return Obx(() {
      if (controller.isProfileLoading.value) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: LinearProgressIndicator(),
        );
      }
      if (controller.hasProfileError.value) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('account_profile_load_failed'.tr),
              TextButton(
                onPressed: controller.refreshProfile,
                child: Text('retry'.tr),
              ),
            ],
          ),
        );
      }
      return const SizedBox.shrink();
    });
  }

  Widget _buildAvailabilityCard() {
    if (!UserStorage().isLoggedIn) return const SizedBox.shrink();
    return Obx(() {
      final available = controller.isAvailable.value;
      final loading = controller.isAvailabilityUpdating.value;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEEF0F4)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'availability_title'.tr,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    available
                        ? 'availability_available'.tr
                        : 'availability_not_available'.tr,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: available ? _availableGreen : _unavailableRed,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    available
                        ? 'availability_hint_on'.tr
                        : 'availability_hint_off'.tr,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: available,
              onChanged: loading ? null : controller.toggleAvailability,
              thumbColor: const WidgetStatePropertyAll(Colors.white),
              trackColor: WidgetStateProperty.resolveWith((states) {
                final c = available ? _availableGreen : _unavailableRed;
                return states.contains(WidgetState.disabled)
                    ? c.withValues(alpha: 0.5)
                    : c;
              }),
              trackOutlineColor:
                  const WidgetStatePropertyAll(Colors.transparent),
            ),
          ],
        ),
      );
    });
  }

  void _showLanguageSheet() {
    final locCtrl = Get.find<LocalizationController>();
    Get.bottomSheet(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'select_language'.tr,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                Obx(
                  () => Column(
                    children: [
                      LanguageOptionTile(
                        language: locCtrl.getLanguageName('en'),
                        isSelected: locCtrl.currentLanguage.value == 'en',
                        onTap: () {
                          locCtrl.setLanguage('en');
                          Get.back();
                        },
                      ),
                      const SizedBox(height: 12),
                      LanguageOptionTile(
                        language: locCtrl.getLanguageName('hi'),
                        isSelected: locCtrl.currentLanguage.value == 'hi',
                        onTap: () {
                          locCtrl.setLanguage('hi');
                          Get.back();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}
