import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../dashboard/dashboard_controller.dart';
import 'profile_controller.dart';
import '../../utils/profile_sync.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    DashboardController? dashCtrl;
    try {
      dashCtrl = Get.find<DashboardController>();
    } catch (_) {}

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Back button ──────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(4.w, 8.h, 16.w, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      onPressed: () {
                        // One-tap back using this screen's navigator.
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                          return;
                        }
                        AppNavigator.back();
                      },
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: 40.w,
                        minHeight: 40.w,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Avatar + Name + Phone ────────────────────
              Obx(() {
                final logo = controller.headerPhoto.value;
                final name = controller.headerName.value;
                final mobile = controller.headerMobile.value;
                final initial = name.isNotEmpty ? name[0].toUpperCase() : 'E';

                return Column(
                  children: [
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.all(3.r),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderLight, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 52.r,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: (logo != null && logo.isNotEmpty)
                            ? ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: logo,
                                  width: 104.r,
                                  height: 104.r,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => _avatarInitial(initial),
                                  errorWidget: (_, __, ___) => _avatarInitial(initial),
                                ),
                              )
                            : _avatarInitial(initial),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      name,
                      style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      mobile,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryLight),
                      textAlign: TextAlign.center,
                    ),
                  ],
                );
              }),

              SizedBox(height: 20.h),

              // ── Stats grid ───────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Obx(() {
                  final stats = dashCtrl?.stats;
                  return GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12.w,
                    mainAxisSpacing: 12.h,
                    childAspectRatio: 1.6,
                    children: [
                      _ProfileStatCard(
                        value: '${stats?.totalActiveJobs ?? 0}',
                        label: TKeys.totalActiveJobs.tr,
                        bgColor: const Color(0xFF8B9BF4),
                        waveColor: const Color(0xFF6B7CE4),
                      ),
                      _ProfileStatCard(
                        value: '${stats?.totalInactiveJobs ?? 0}',
                        label: TKeys.inactiveJobs.tr,
                        bgColor: const Color(0xFFE89A80),
                        waveColor: const Color(0xFFD07860),
                      ),
                      _ProfileStatCard(
                        value: '${stats?.totalUserRequestedJobs ?? 0}',
                        label: TKeys.jobRequests.tr,
                        bgColor: const Color(0xFFD4B06A),
                        waveColor: const Color(0xFFBE9848),
                      ),
                      _ProfileStatCard(
                        value: '${stats?.totalHiredStaff ?? 0}',
                        label: TKeys.hiredCandidates.tr,
                        bgColor: const Color(0xFF7EC99A),
                        waveColor: const Color(0xFF58B070),
                      ),
                    ],
                  );
                }),
              ),

              SizedBox(height: 8.h),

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
                    ProfileSync.refreshEverywhere(showLoading: false)
                        .catchError((_) {}),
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
                onTap:
                    () => Get.toNamed(
                      AppRoutes.language,
                      arguments: {'fromApp': true},
                    ),
              ),

              _ProfileMenuItem(
                icon: Icons.power_settings_new_rounded,
                label: TKeys.logout.tr,
                destructive: true,
                onTap: () => _confirmLogout(context, controller),
              ),

              SizedBox(height: 32.h),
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

  void _confirmLogout(BuildContext context, ProfileController controller) {
    Get.dialog(
      AlertDialog(
        title: Text(TKeys.logout.tr, style: AppTextStyles.heading4),
        content: Text(
          TKeys.logoutMessage.tr,
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              TKeys.cancel.tr,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.logout();
            },
            child: Text(
              TKeys.logout.tr,
              style: AppTextStyles.labelMedium.copyWith(color: AppColors.error),
            ),
          ),
        ],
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
        borderRadius: BorderRadius.circular(16.r),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: child,
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.value,
    required this.label,
    required this.bgColor,
    required this.waveColor,
  });

  final String value;
  final String label;
  final Color bgColor;
  final Color waveColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16.r),
      child: ColoredBox(
        color: bgColor,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _ProfileWavePainter(waveColor)),
            ),
            Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.92),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileWavePainter extends CustomPainter {
  const _ProfileWavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.60)
      ..cubicTo(
        size.width * 0.22, size.height * 0.38,
        size.width * 0.48, size.height * 0.80,
        size.width * 0.72, size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.86, size.height * 0.42,
        size.width * 0.94, size.height * 0.50,
        size.width, size.height * 0.46,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ProfileWavePainter oldDelegate) =>
      oldDelegate.color != color;
}

// ─── Menu item row ─────────────────────────────────────────────────────────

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
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 4.h),
      child: _ProfileCard(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22.sp,
                  color: destructive ? AppColors.error : AppColors.textSecondaryLight,
                ),
                SizedBox(width: 12.w),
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
                    size: 20.sp,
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
