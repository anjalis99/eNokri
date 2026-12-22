import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/banner_loading.dart';
import '../../../shared/job_activity_notice.dart';
import '../../../shared/open_banner_link.dart';
import '../../../shared/promo_banner_layout.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/localization_controller.dart';
import '../../controllers/my_jobs_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/premium_controller.dart';
import '../../data/app_features_model.dart';
import '../../routes/app_pages.dart';
import '../../services/app_settings_service.dart';
import '../../services/job_categories_loader.dart';
import '../../themes/app_colors.dart';
import '../../widgets/category_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/banner_aspect_builder.dart';
import '../../widgets/language_option_tile.dart';
import '../../widgets/profile_completion_card.dart';
import '../../widgets/premium_chip.dart';
import '../../widgets/expiry_alert_banner.dart';
import '../../controllers/category_jobs_controller.dart';
import '../../data/api_config.dart';
import '../../data/api_service.dart';
import '../../data/user_storage.dart';
import '../../utils/app_utils.dart';
import '../../utils/seeker_scroll.dart';

class HomeApplicationActivityBanner extends StatelessWidget {
  const HomeApplicationActivityBanner({super.key, this.controller});

  final MyJobsController? controller;

  @override
  Widget build(BuildContext context) {
    final jobs = controller ?? Get.find<MyJobsController>();
    return Obx(() {
      final app = jobs.nextHomeActivity;
      if (app == null) return const SizedBox.shrink();
      final outcome = JobActivityNotice.fromStatus(app.status);
      final isRejected = app.status == 'rejected';
      final colorScheme = Theme.of(context).colorScheme;

      final (icon, color) = switch (app.status) {
        'shortlisted' => (
          Icons.bookmark_added_outlined,
          const Color(0xFF6544AB),
        ),
        'hired' => (Icons.verified_outlined, const Color(0xFF086654)),
        'rejected' => (Icons.cancel_outlined, colorScheme.error),
        _ => (Icons.person_add_alt_1_rounded, AppColors.primary),
      };
      final title = app.jobTitle.isEmpty ? app.job.title : app.jobTitle;
      final textTheme = Theme.of(context).textTheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: color.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: color.withValues(alpha: 0.24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (!jobs.dismissHomeActivity(app)) return;
                Get.toNamed(Routes.myJobDetail, arguments: app);
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Icon(
                          icon,
                          size: 19,
                          color: isRejected ? colorScheme.onError : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'new_job_activity'.tr,
                            style: textTheme.labelSmall?.copyWith(color: color),
                          ),
                          if (outcome != null)
                            Text(
                              isRejected
                                  ? 'application_rejected_activity'.tr
                                  : outcome.title,
                              style: textTheme.labelLarge?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              children: [
                                for (final entry in jobs.homeActivityCounts.entries)
                                  if (entry.value > 0)
                                    Text(
                                      '${entry.key}_count'.trParams({
                                        'count': '${entry.value}',
                                      }),
                                      style: textTheme.labelLarge?.copyWith(
                                        color: entry.key == app.status ? color : null,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                              ],
                            ),
                          if (title.isNotEmpty)
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => jobs.dismissHomeActivity(app),
                      icon: Icon(Icons.close_rounded, color: color, size: 19),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class HomeTab extends GetView<HomeController> {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFAF8F5),
      child: SafeArea(
        child: Column(
          children: [
            const HomeApplicationActivityBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refreshAll,
                color: AppColors.primary,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.axis != Axis.vertical) return false;
                    if (notification is ScrollStartNotification ||
                        notification is ScrollUpdateNotification ||
                        notification is UserScrollNotification) {
                      _HomeBannerCarouselState.pauseForHomeScroll();
                    }
                    return false;
                  },
                  child: CustomScrollView(
                    physics: SeekerScroll.physics,
                    cacheExtent: 420,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 16),
                            _buildSearch(context),
                            const SizedBox(height: 12),
                            _buildExpiryAlertBanner(),
                            _buildNewJobNotificationToggle(),
                            _buildProfileCompletionCard(),
                            _HomeBannerCarousel(controller: controller),
                            _buildCategoriesSection(),
                            Padding(
                              padding: const EdgeInsets.only(top: 16, bottom: 12),
                              child: _buildAboutSection(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PremiumController? get _premium => Get.isRegistered<PremiumController>()
      ? Get.find<PremiumController>()
      : null;

  Widget _buildExpiryAlertBanner() {
    final premium = _premium;
    if (premium == null) return const SizedBox.shrink();
    return Obx(() {
      final alert = premium.expiryAlert.value;
      if (alert == null || !premium.showExpiryBanner) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: ExpiryAlertBanner(
          alert: alert,
          onTap: () => Get.toNamed(Routes.premiumPlans),
          onDismiss: premium.dismissExpiryAlert,
        ),
      );
    });
  }

  Widget _buildNewJobNotificationToggle() {
    if (!UserStorage().isLoggedIn) return const SizedBox.shrink();
    return Obx(() {
      final enabled = controller.newJobNotificationsEnabled.value;
      final loading = controller.isNewJobNotificationUpdating.value;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFDEEE4),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.notifications_none_rounded,
                  color: Color(0xFFC2500F)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('new_job_alerts_title'.tr,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A))),
                Text('new_job_alerts_subtitle'.tr,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF666666))),
              ],
            )),
            Switch(
              value: enabled,
              onChanged: loading ? null : controller.toggleNewJobNotifications,
              activeTrackColor: const Color(0xFF0B4F96),
              activeThumbColor: Colors.white,
            ),
          ]),
        ),
      );
    });
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF0B4F96),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final profile = Row(
                children: [
                  Obx(() {
                    final photo = controller.profilePhoto.value;
                    return Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFFF8A3D), width: 3),
                      ),
                      child: ClipOval(
                        child: photo.isNotEmpty
                            ? Image.network(photo, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person_rounded, color: Color(0xFF0B4F96)))
                            : const Icon(Icons.person_rounded, color: Color(0xFF0B4F96)),
                      ),
                    );
                  }),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('hello_wave'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        Obx(() {
                          final badge = _premium?.subscription.value.premiumBadge;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                controller.userName.value,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              if (badge != null)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: PremiumChip(label: badge, compact: true),
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              );
              final actions = Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [_buildLanguageChip(), _buildNotificationButton()],
              );
              if (constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(16) > 22) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [profile, const SizedBox(height: 10), actions],
                );
              }
              return Row(
                children: [Expanded(child: profile), const SizedBox(width: 8), actions],
              );
            },
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'home_hero_title'.tr,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1.18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageChip() {
    final locCtrl = Get.find<LocalizationController>();
    return Obx(() {
      final lang = locCtrl.currentLanguage.value;
      final label = locCtrl.getLanguageName(lang);
      return Material(
        color: const Color(0xFF316BA8),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: _showLanguageSheet,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, maxWidth: 140),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.language_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 4),
                Flexible(child: Text(label,
                    style: const TextStyle(color: Colors.white, fontSize: 12))),
              ]),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildNotificationButton() {
    final notifCtrl = Get.find<NotificationController>();
    return Material(
      color: const Color(0xFF316BA8),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          await Get.toNamed(Routes.notifications);
          await controller.refreshNotificationCount();
        },
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 25),
            Positioned(top: 0, right: 0, child: Obx(() {
              final count = notifCtrl.unreadCount.value;
              if (count <= 0) return const SizedBox.shrink();
              return Container(
                constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFC2500F), shape: BoxShape.circle),
                child: Text(count > 9 ? '9+' : '$count',
                    style: const TextStyle(color: Colors.white, fontSize: 10,
                        fontWeight: FontWeight.w700)),
              );
            })),
          ]),
        ),
      ),
    );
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
                        flagEmoji: '🇬🇧',
                        isSelected: locCtrl.currentLanguage.value == 'en',
                        onTap: () {
                          locCtrl.setLanguage('en');
                          Get.back();
                        },
                      ),
                      const SizedBox(height: 12),
                      LanguageOptionTile(
                        language: locCtrl.getLanguageName('hi'),
                        flagEmoji: '🇮🇳',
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

  Widget _buildProfileCompletionCard() {
    return Obx(() {
      if (!controller.showProfileCompletionCard) {
        return const SizedBox.shrink();
      }
      return ProfileCompletionCard(
        percent: controller.profileCompletionPercent.value,
        onComplete: controller.openProfileCompletion,
        onLater: controller.dismissProfileCard,
      );
    });
  }

  Widget _buildSearch(BuildContext context) {
    final settings = AppSettingsService.to;
    const blue = Color(0xFF0B4F96);
    const iconTargetSize = 48.0;
    const searchSpacing = 8.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1C000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'seeker_section_search_jobs'.tr,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'seeker_section_search_jobs_desc'.tr,
              style: const TextStyle(fontSize: 12, color: AppColors.textLabel),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: iconTargetSize + searchSpacing,
              ),
              child: Text(
                'home_what_job'.tr,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: controller.openSearchFromHome,
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          Ink(
                            width: iconTargetSize,
                            height: iconTargetSize,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF2FB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.search_rounded,
                              color: blue,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: searchSpacing),
                          Expanded(
                            child: SizedBox(
                              height: iconTargetSize,
                              child: Ink(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F7F7),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBFC5CB),
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    'search_keyword_placeholder'.tr,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      color: Color(0xFF777777),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: searchSpacing),
                IconButton(
                  tooltip: 'filter'.tr,
                  onPressed: () => _showFilterBottomSheet(context),
                  constraints: const BoxConstraints(
                    minWidth: iconTargetSize,
                    minHeight: iconTargetSize,
                  ),
                  icon: const Icon(Icons.tune_rounded, color: blue, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Obx(
              () => ElevatedButton.icon(
                onPressed: controller.openSearchFromHome,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text('home_search_button'.tr),
                style: ElevatedButton.styleFrom(
                  backgroundColor: settings.secondaryColor.value,
                  foregroundColor: settings.textInverseColor.value,
                  elevation: 0,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _FilterSheet(),
    );
  }

  /// Admin banner spec is 1200×600 (2:1).
  static const double _bannerAspect = PromoBannerLayout.fallbackAspect;

  Future<void> _openAllJobs() async {
    Get.delete<CategoryJobsController>(force: true);
    await Get.toNamed(
      Routes.categoryJobs,
      arguments: {
        'title': 'all_jobs'.tr,
        'categoryName': 'all_jobs'.tr,
        'isAllJobs': true,
      },
    );
    await controller.refreshJobsBadgeNow();
  }

  Widget _buildAllJobsCard() {
    return Obx(() {
      final unseenCount = controller.displayNewJobsCount;
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _openAllJobs,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF3FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        'assets/icons/All.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.work_rounded,
                          color: Color(0xFF2456AE),
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  if (unseenCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        constraints: const BoxConstraints(minWidth: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          unseenCount > 99 ? '99+' : '$unseenCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'all_jobs'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unseenCount > 0) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'new_jobs_count'.trParams({'count': '$unseenCount'}),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE53935),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildViewAllCard(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _showAllCategoriesSheet(context),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E6),
                borderRadius: BorderRadius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    // Warm / teal shift so View All differs from All Jobs
                    0.55, 0.25, 0.10, 0, 35,
                    0.15, 0.75, 0.20, 0, 20,
                    0.05, 0.25, 0.95, 0, 45,
                    0, 0, 0, 1, 0,
                  ]),
                  child: Image.asset(
                    'assets/icons/view_all.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/icons/All.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.apps_rounded,
                        color: Color(0xFFE85A23),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'view_all'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverGridDelegate _categoryGrid(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    const spacing = 12.0;
    final minTileWidth = 82 * scale.clamp(1.0, 2.0);
    final columns = ((width - 40 + spacing) / (minTileWidth + spacing))
        .floor()
        .clamp(1, width >= 500 ? 4 : 3);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      // Leave room for the icon, three title lines, and the new-jobs count.
      mainAxisExtent: 75 + 45 * scale + MediaQuery.textScalerOf(context).scale(10) * 1.2,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
    );
  }

  Widget _buildCategoriesSection() {
    return Obx(() {
      final loading = controller.isCategoriesLoading.value;
      // Home grid: All Jobs + up to 14 categories; 15th slot = View All box
      const homeCategoryLimit = 14;
      final totalCats = controller.allCategories.length;
      final showViewAll = !loading && totalCats > homeCategoryLimit;
      final cats = controller.homeCategoryPreview(homeCategoryLimit);
      final showEmpty = !loading && cats.isEmpty;
      final showRetry = showEmpty && controller.hasCategoriesError.value;
      final emptyMessage = controller.hasCategoryCity
          ? 'no_job_categories_in_city'
          : 'select_city_for_job_categories';
      // While loading with no cache, keep All Jobs + 5 skeleton tiles.
      final skeletonCount = (loading && cats.isEmpty) ? 5 : 0;
      final catCount = cats.length;
      final gridCount =
          1 + catCount + skeletonCount + (showViewAll ? 1 : 0);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'job_categories'.tr,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'home_categories_subtitle'.tr,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textGray,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) => GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              gridDelegate: _categoryGrid(context, constraints.maxWidth),
              itemCount: gridCount,
              itemBuilder: (_, i) {
                if (i == 0) return _buildAllJobsCard();
                if (showViewAll && i == gridCount - 1) {
                  return _buildViewAllCard(context);
                }
                final catIndex = i - 1;
                if (catIndex < cats.length) {
                  return CategoryCard(category: cats[catIndex], index: catIndex);
                }
                return _CategorySkeletonTile(index: catIndex);
              },
            ),
          ),
          if (showEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      (showRetry ? 'job_categories_load_failed' : emptyMessage)
                          .tr,
                      style: TextStyle(
                        fontSize: 12,
                        color: showRetry
                            ? Colors.red.shade700
                            : AppColors.textGray,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (showRetry)
                    TextButton(
                      onPressed: () =>
                          controller.fetchCategories(forceRefresh: true),
                      child: Text('retry_load_categories'.tr),
                    ),
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _buildAboutSection(BuildContext context) {
    return Obx(() {
      final about = controller.aboutSection.value;
      final title =
          AppUtils.localizedApiText(about?.title ?? '', 'about_oho_title');
      final description = AppUtils.localizedApiText(
        about?.description ?? '',
        'about_oho_body',
      );
      var apiFeatures = about?.features ?? const <AppFeatureItem>[];
      if (AppUtils.isEnglishUi &&
          apiFeatures.any(
            (f) => AppUtils.hasDevanagari('${f.title}${f.description}'),
          )) {
        apiFeatures = const <AppFeatureItem>[];
      }

      final featureWidgets = apiFeatures.isNotEmpty
          ? List.generate(apiFeatures.length, (i) {
              final f = apiFeatures[i];
              return _AboutFeature(
                icon: f.iconData,
                bgColor: f.color,
                title: f.title,
                subtitle: f.description,
                imageUrl: f.image,
              );
            })
          : [
              _AboutFeature(
                icon: Icons.check_circle_rounded,
                bgColor: AppColors.orange,
                title: 'verified_opportunities'.tr,
                subtitle: 'verified_opportunities_desc'.tr,
              ),
              _AboutFeature(
                icon: Icons.travel_explore_rounded,
                bgColor: AppColors.primary,
                title: 'support_24_7'.tr,
                subtitle: 'support_24_7_desc'.tr,
              ),
              _AboutFeature(
                icon: Icons.verified_user_rounded,
                bgColor: const Color(0xFF2E9B5C),
                title: 'safe_secure'.tr,
                subtitle: 'safe_secure_desc'.tr,
              ),
            ];

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFDEEE4), Color(0xFFFDEEE4)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFFFDCC8), width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 50 / 50 — image | title + description
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
                        child: AspectRatio(
                          aspectRatio: 1.15,
                          child: const AppLogo(centered: true),
                        ),
                      ),
                    ),
                    Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.orange.withValues(alpha: 0.15),
                            AppColors.orange.withValues(alpha: 0.55),
                            AppColors.orange.withValues(alpha: 0.15),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                                letterSpacing: -0.2,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 36,
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppColors.orange,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              description,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF4A4A4A),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (featureWidgets.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 8.0;
                      final textScale =
                          MediaQuery.textScalerOf(context).scale(12) / 12;
                      final columns =
                          ((constraints.maxWidth + gap) / (96 * textScale))
                              .floor()
                              .clamp(1, 3);
                      final itemWidth =
                          (constraints.maxWidth - (columns - 1) * gap) / columns;

                      return Column(
                        children: [
                          for (var start = 0;
                              start < featureWidgets.length;
                              start += columns) ...[
                            if (start > 0) const SizedBox(height: gap),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var index = start;
                                      index < start + columns &&
                                          index < featureWidgets.length;
                                      index++) ...[
                                    if (index > start)
                                      const SizedBox(width: gap),
                                    SizedBox(
                                      width: itemWidth,
                                      child: featureWidgets[index],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  void _showAllCategoriesSheet(BuildContext context) {
    Get.bottomSheet(
      Container(
        height: Get.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'all_categories'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: Get.back,
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                final cats = controller.allCategories;
                return LayoutBuilder(
                  builder: (context, constraints) => GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    gridDelegate: _categoryGrid(context, constraints.maxWidth),
                    itemCount: cats.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return _buildAllJobsCard();
                      }
                      final cat = cats[i - 1];
                      return CategoryCard(
                        category: cat,
                        index: i - 1,
                        onTap: () {
                          Get.back();
                          CategoryCard.openCategoryJobs(cat);
                        },
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

// ── Filter Bottom Sheet ───────────────────────────────────────────────────
class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  final _minSalaryCtrl = TextEditingController();
  final _maxSalaryCtrl = TextEditingController();

  String? _selectedJobType;
  int? _selectedCategoryId;
  List<Map<String, dynamic>> _categories = [];
  bool _loadingCategories = true;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _loadFilterOptions();
  }

  @override
  void dispose() {
    _minSalaryCtrl.dispose();
    _maxSalaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    try {
      var parsed = <Map<String, dynamic>>[];
      try {
        final res = await ApiService().getAuth(ApiConfig.filterOptionsEndpoint);
        if (res['success'] == true) {
          final opts = res['data']?['filter_options'] as Map<String, dynamic>?;
          final cats = opts?['categories'] as List? ?? [];
          for (final raw in cats) {
            if (raw is! Map) continue;
            final map = Map<String, dynamic>.from(raw);
            final isParent = map['is_parent'] == true ||
                map['parent_id'] == null ||
                map['parent_id'] == 0;
            if (!isParent) continue;
            final id = _asInt(map['id']);
            final name = map['name']?.toString().trim() ?? '';
            if (id == null || id <= 0 || name.isEmpty) continue;
            parsed.add({'id': id, 'name': name});
          }
        }
      } catch (_) {
        // Fall through to the shared category catalog.
      }

      if (parsed.isEmpty) {
        final loaded = await JobCategoriesLoader.load();
        parsed = loaded
            .map((c) => <String, dynamic>{'id': c.id, 'name': c.name})
            .toList();
      }
      if (mounted) setState(() => _categories = parsed);
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  Future<void> _applyFilter() async {
    final min = int.tryParse(_minSalaryCtrl.text.trim());
    final max = int.tryParse(_maxSalaryCtrl.text.trim());
    if (min != null && max != null && min > max) {
      AppUtils.showError('min_salary_greater_than_max'.tr);
      return;
    }

    setState(() => _isApplying = true);
    try {
      final isAllCategories = _selectedCategoryId == null;
      String title = isAllCategories ? 'all_jobs'.tr : 'filter_results'.tr;
      if (!isAllCategories) {
        try {
          final cat = _categories.firstWhere(
            (c) => c['id'] == _selectedCategoryId,
          );
          final name = cat['name']?.toString().trim() ?? '';
          if (name.isNotEmpty) title = name;
        } catch (_) {}
      }

      if (!mounted) return;
      Navigator.pop(context);
      Get.delete<CategoryJobsController>(force: true);
      Get.toNamed(
        Routes.categoryJobs,
        arguments: {
          'title': title,
          'categoryName': title,
          // All Categories → same live list as All Jobs (/jobs/filters).
          'isAllJobs': isAllCategories,
          if (!isAllCategories) 'categoryId': _selectedCategoryId,
          if (min != null) 'minSalary': min,
          if (max != null) 'maxSalary': max,
          if (_selectedJobType != null) 'jobType': _selectedJobType,
          'forceFetch': true,
        },
      );
    } catch (e) {
      if (mounted) {
        AppUtils.showError(e.toString());
      }
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'apply_filter'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'filter_intro'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Category
              Text(
                'preferred_job_category'.tr,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 8),
              _loadingCategories
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.greyLight,
                        border: Border.all(color: AppColors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          isExpanded: true,
                          value: _selectedCategoryId,
                          hint: Text(
                            'select'.tr,
                            style: const TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.grey,
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(
                                'all_categories'.tr,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            ..._categories.map(
                              (c) => DropdownMenuItem<int?>(
                                value: c['id'] as int,
                                child: Text(
                                  c['name'] as String,
                                  style: const TextStyle(fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setState(() => _selectedCategoryId = val),
                        ),
                      ),
                    ),
              const SizedBox(height: 16),

              // Salary
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'expected_min_salary'.tr,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _FilterInputField(
                          controller: _minSalaryCtrl,
                          hint: 'enter_amount'.tr,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'expected_max_salary'.tr,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _FilterInputField(
                          controller: _maxSalaryCtrl,
                          hint: 'enter_amount'.tr,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Job Type
              Text(
                'job_type'.tr,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _JobTypeToggle(
                      label: 'full_time'.tr,
                      value: 'full_time',
                      selected: _selectedJobType,
                      onTap: (v) => setState(
                        () =>
                            _selectedJobType = _selectedJobType == v ? null : v,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _JobTypeToggle(
                      label: 'part_time'.tr,
                      value: 'part_time',
                      selected: _selectedJobType,
                      onTap: (v) => setState(
                        () =>
                            _selectedJobType = _selectedJobType == v ? null : v,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Apply button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _isApplying ? null : _applyFilter,
                  child: _isApplying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'apply_filter'.tr,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Filter input field helper ──────────────────────────────────────────────
class _FilterInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  const _FilterInputField({
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          isDense: true,
        ),
      ),
    );
  }
}

// ── Job type toggle button ─────────────────────────────────────────────────
class _JobTypeToggle extends StatelessWidget {
  final String label;
  final String value;
  final String? selected;
  final void Function(String) onTap;

  const _JobTypeToggle({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.greyLight,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.grey,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : Colors.grey,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _AboutFeature extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final String title;
  final String subtitle;
  final String? imageUrl;

  const _AboutFeature({
    required this.icon,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    final iconBg = bgColor.withValues(alpha: 0.14);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Icon(icon, size: 22, color: bgColor),
                  )
                : Icon(icon, size: 22, color: bgColor),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF6B6B6B),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBannerCarousel extends StatefulWidget {
  final HomeController controller;
  const _HomeBannerCarousel({required this.controller});

  @override
  State<_HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<_HomeBannerCarousel> {
  static _HomeBannerCarouselState? _active;

  Timer? _resumeTimer;
  bool _paused = false;

  HomeController get controller => widget.controller;

  static void pauseForHomeScroll() => _active?._pause();

  @override
  void initState() {
    super.initState();
    _active = this;
  }

  @override
  void dispose() {
    if (identical(_active, this)) _active = null;
    _resumeTimer?.cancel();
    super.dispose();
  }

  void _pause() {
    _resumeTimer?.cancel();
    if (!_paused && mounted) {
      setState(() => _paused = true);
    }
    _resumeTimer = Timer(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      setState(() => _paused = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Obx(() {
          final bannerList = controller.banners.toList();
          final cardW =
              constraints.maxWidth - (PromoBannerLayout.horizontalPadding * 2);

          if (controller.isBannerLoading.value && bannerList.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                PromoBannerLayout.horizontalPadding,
                12,
                PromoBannerLayout.horizontalPadding,
                10,
              ),
              child: BannerLoadingCard(
                height: PromoBannerLayout.heightForWidth(
                  cardW,
                  HomeTab._bannerAspect,
                ),
                indicatorColor: AppColors.primary,
              ),
            );
          }

          if (bannerList.isEmpty) return const SizedBox.shrink();

          return BannerAspectBuilder(
            imageUrls: bannerList
                .map((b) => b.image ?? '')
                .where((u) => u.isNotEmpty)
                .toList(),
            fallbackAspect: HomeTab._bannerAspect,
            builder: (context, aspect) {
              final imageH = PromoBannerLayout.heightForWidth(cardW, aspect);
              return Column(
                children: [
                  const SizedBox(height: 12),
                  CarouselSlider.builder(
                    key: ValueKey(bannerList.map((b) => b.id).join(',')),
                    itemCount: bannerList.length,
                    itemBuilder: (context, index, _) {
                      final banner = bannerList[index];
                      return GestureDetector(
                        onTap: () => openBannerLink(banner.redirectUrl),
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: PromoBannerLayout.horizontalPadding,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(
                              PromoBannerLayout.borderRadius,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x12000000),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              PromoBannerLayout.borderRadius,
                            ),
                            child: banner.image != null &&
                                    banner.image!.isNotEmpty
                                ? _bannerImage(
                                    banner.image!,
                                    banner.title,
                                    imageH,
                                  )
                                : _bannerPlaceholder(banner.title, imageH),
                          ),
                        ),
                      );
                    },
                    options: CarouselOptions(
                      height: imageH,
                      viewportFraction: 1,
                      autoPlay: !_paused && bannerList.length > 1,
                      autoPlayInterval: const Duration(seconds: 4),
                      autoPlayAnimationDuration:
                          const Duration(milliseconds: 500),
                      autoPlayCurve: Curves.easeInOut,
                      pauseAutoPlayOnTouch: true,
                      pauseAutoPlayOnManualNavigate: true,
                      enableInfiniteScroll: bannerList.length > 1,
                      enlargeCenterPage: false,
                      onPageChanged: (index, reason) {
                        controller.currentBannerIndex.value = index;
                      },
                    ),
                  ),
                  if (bannerList.length > 1) ...[
                    const SizedBox(height: 10),
                    Obx(
                      () => Wrap(
                        alignment: WrapAlignment.center,
                        runSpacing: 4,
                        children: List.generate(
                          bannerList.length,
                          (i) => _Dot(
                            isActive: i == controller.currentBannerIndex.value,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          );
        });
      },
    );
  }

  Widget _bannerImage(String url, String title, double height) {
    return ColoredBox(
      color: Colors.white,
      child: CachedNetworkImage(
        imageUrl: url,
        width: double.infinity,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        memCacheWidth: 1200,
        fadeInDuration: Duration.zero,
        placeholder: (_, __) => BannerLoadingCard(
          height: height,
          indicatorColor: AppColors.primary,
        ),
        errorWidget: (_, __, ___) => _bannerPlaceholder(title, height),
      ),
    );
  }

  Widget _bannerPlaceholder(String title, [double height = 154]) {
    return Container(
      height: height,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEBF3FF), Color(0xFFD6E8FF)],
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool isActive;
  const _Dot({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: isActive ? 8 : 6,
      height: isActive ? 8 : 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? AppColors.primary : const Color(0xFFD0D5DD),
      ),
    );
  }
}

class _CategorySkeletonTile extends StatelessWidget {
  final int index;
  const _CategorySkeletonTile({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: 48,
            height: 10,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}
