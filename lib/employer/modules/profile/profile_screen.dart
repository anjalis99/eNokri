import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/employer_form_layout.dart';
import '../dashboard/dashboard_controller.dart';
import 'profile_controller.dart';
import '../../utils/profile_sync.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    final dashboard = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : null;

    Widget buildStats() {
      final stats = dashboard?.stats;
      final cards = [
        _ProfileStatCard(
          value: stats?.totalActiveJobs ?? 0,
          label: TKeys.totalActiveJobs.tr,
        ),
        _ProfileStatCard(
          value: stats?.totalInactiveJobs ?? 0,
          label: TKeys.inactiveJobs.tr,
        ),
        _ProfileStatCard(
          value: stats?.totalUserRequestedJobs ?? 0,
          label: TKeys.jobRequests.tr,
        ),
        _ProfileStatCard(
          value: stats?.totalHiredStaff ?? 0,
          label: TKeys.hiredCandidates.tr,
        ),
      ];
      return LayoutBuilder(
        builder: (context, constraints) {
          final largeLabels = MediaQuery.textScalerOf(context).scale(14) >= 24;
          final columns = constraints.maxWidth < (largeLabels ? 400 : 252)
              ? 1
              : 2;
          return Column(
            children: [
              for (var index = 0; index < cards.length; index += columns)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: columns == 1
                      ? cards[index]
                      : IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: cards[index]),
                              const SizedBox(width: 10),
                              Expanded(child: cards[index + 1]),
                            ],
                          ),
                        ),
                ),
            ],
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: EmployerFormScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppBackButton(),
              ),
              // ── Avatar + Name + Phone ────────────────────
              Obx(() {
                final logo = controller.headerPhoto.value;
                final name = controller.headerName.value;
                final mobile = controller.headerMobile.value;
                final initial = name.isNotEmpty ? name[0].toUpperCase() : 'E';

                return _ProfileCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.borderLight,
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 40,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.1,
                            ),
                            child: (logo != null && logo.isNotEmpty)
                                ? ClipOval(
                                    child: CachedNetworkImage(
                                      imageUrl: logo,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          _avatarInitial(initial),
                                      errorWidget: (_, __, ___) =>
                                          _avatarInitial(initial),
                                    ),
                                  )
                                : _avatarInitial(initial),
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          name,
                          style: AppTextStyles.heading3.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 4),
                        Text(
                          mobile,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              SizedBox(height: 20),

              if (dashboard == null) buildStats() else Obx(buildStats),
              const SizedBox(height: 8),

              // ── Menu items ───────────────────────────────
              _ProfileMenuItem(
                icon: Icons.person_outline_rounded,
                label: TKeys.personalInformation.tr,
                onTap: () async {
                  final result = await Get.toNamed(AppRoutes.editProfile);
                  controller.syncHeaderFromCache();
                  if (result is String && result.trim().isNotEmpty) {
                    controller.showSuccess(result.trim());
                  }
                  unawaited(
                    ProfileSync.refreshEverywhere(
                      showLoading: false,
                    ).catchError((_) {}),
                  );
                },
              ),
              _ProfileMenuItem(
                icon: Icons.business_center_outlined,
                label: TKeys.companyProfile.tr,
                onTap: () async {
                  await Get.toNamed(AppRoutes.editCompany);
                  controller.syncHeaderFromCache();
                  await ProfileSync.refreshEverywhere(showLoading: false);
                },
              ),
              _ProfileMenuItem(
                icon: Icons.school_outlined,
                label: TKeys.hrInformation.tr,
                onTap: () => Get.toNamed(AppRoutes.hrInformation),
              ),
              _ProfileMenuItem(
                icon: Icons.bookmark_border_rounded,
                label: TKeys.savedCandidates.tr,
                onTap: () => Get.toNamed(AppRoutes.savedCandidates),
              ),
              _ProfileMenuItem(
                icon: Icons.workspace_premium_rounded,
                label: TKeys.subscriptionPlans.tr,
                onTap: () => Get.toNamed(AppRoutes.subscription),
              ),
              _ProfileMenuItem(
                icon: Icons.translate_rounded,
                label: TKeys.language.tr,
                onTap: () => Get.toNamed(
                  AppRoutes.language,
                  arguments: {'fromApp': true},
                ),
              ),

              _ProfileMenuItem(
                icon: Icons.power_settings_new_rounded,
                label: TKeys.logout.tr,
                destructive: true,
                onTap: () => _confirmLogout(controller),
              ),

              SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarInitial(String initial) => Text(
    initial,
    style: AppTextStyles.heading1.copyWith(color: AppColors.primary),
  );

  void _confirmLogout(ProfileController controller) {
    Get.dialog(
      AppCommonDialog(
        title: TKeys.logout.tr,
        message: TKeys.logoutMessage.tr,
        confirmLabel: TKeys.logout.tr,
        isDestructive: true,
        onCancel: () => Get.back(),
        onConfirm: () {
          Get.back();
          controller.logout();
        },
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardLight,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: child,
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  final int value;
  final String label;

  const _ProfileStatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return _ProfileCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$value',
              style: AppTextStyles.heading1.copyWith(
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: _ProfileCard(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: destructive ? AppColors.error : AppColors.secondary,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: destructive
                        ? AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          )
                        : AppTextStyles.bodyMedium,
                  ),
                ),
                if (!destructive)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textHintLight,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
