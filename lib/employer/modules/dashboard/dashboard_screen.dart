import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../shared/banner_loading.dart';
import '../../../shared/open_banner_link.dart';
import '../../../shared/promo_banner_layout.dart';

import '../../localization/translation_keys.dart';
import '../../controllers/language_controller.dart';
import '../../models/banner_model.dart';
import '../../models/employer_about_model.dart';
import '../../models/home_job_activity.dart';
import '../../models/job_model.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../../core/session/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_logo_widget.dart';
import '../../widgets/banner_aspect_builder.dart';
import '../../widgets/job_pipeline_count_chips.dart';
import '../../utils/scroll_helpers.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/shimmer_loader.dart';
import '../main/main_controller.dart';
import '../notifications/notifications_controller.dart';
import '../../../shared/card_status_row.dart';
import '../job_requests/job_requests_controller.dart';
import '../job_requests/widgets/job_request_card_widget.dart';
import '../jobs/jobs_controller.dart';
import '../profile/profile_binding.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_controller.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Own controller so Home does not share PrimaryScrollController with the
  /// My Jobs list kept alive in the main IndexedStack.
  final ScrollController _scrollController = ScrollController();
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: const _DrawerMore(),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            ColoredBox(
              color: AppColors.cardLight,
              child: SafeArea(
                bottom: false,
                child: _DashboardHeader(
                  onRefresh: () => _refreshKey.currentState?.show(),
                ),
              ),
            ),
            _HomeJobActivityBanner(controller: controller),
            Expanded(
              child: RefreshIndicator(
                key: _refreshKey,
                color: AppColors.primary,
                onRefresh: () async {
                  await controller.loadDashboard(showLoading: false);
                  if (Get.isRegistered<JobRequestsController>()) {
                    await Get.find<JobRequestsController>().onRefresh();
                  }
                },
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.depth != 0 || n.metrics.axis != Axis.vertical) {
                      return false;
                    }
                    // Interrupt in-flight banner page animation only once at start.
                    if (n is ScrollStartNotification || n is UserScrollNotification) {
                      controller.noteDashboardScroll(interruptBanner: true);
                    } else if (n is ScrollUpdateNotification) {
                      controller.noteDashboardScroll();
                    }
                    return false;
                  },
                  child: ScrollConfiguration(
                    behavior: const EmployerScrollBehavior(),
                    child: CustomScrollView(
                      key: const PageStorageKey<String>('employer_home_scroll'),
                      controller: _scrollController,
                      primary: false,
                      cacheExtent: 900,
                      physics: EmployerScroll.physics,
                      slivers: [
                        SliverToBoxAdapter(
                          child: RepaintBoundary(child: _DashboardWelcome()),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: _HomeBannerCarousel(controller: controller),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: _HeroCard(controller: controller),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(child: const _PostJobBanner()),
                        ),
                        // SliverToBoxAdapter(child: _CategoryStrip(controller: controller)),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: _StatsGrid(controller: controller),
                          ),
                        ),
                        // SliverToBoxAdapter(child: const _JobOnOffTipBanner()),
                        SliverToBoxAdapter(
                          child: _ActiveJobsHeader(controller: controller),
                        ),
                        _JobsSliver(controller: controller),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(child: const _PromoSubscription()),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: const _DashboardSectionsGuide(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(child: const _QuickAccess()),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(child: const _NearbyLocationSection()),
                        ),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: _HomeAboutSection(controller: controller),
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
    );
  }
}

// ─── Header ────────────────────────────────────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  final VoidCallback onRefresh;
  const _DashboardHeader({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64.h,
      child: Padding(
        padding: EdgeInsets.only(right: 8.w),
        child: Row(
          children: [
            // Menu + brand logo (display only — no outline / navigation).
            Builder(
              builder: (drawerCtx) => IconButton(
                padding: EdgeInsets.zero,
                constraints: BoxConstraints(minWidth: 40.w, minHeight: 40.h),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.menu_rounded,
                  size: 26.sp,
                  color: AppColors.iconLight,
                ),
                onPressed: () => Scaffold.of(drawerCtx).openDrawer(),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: Offset(-4.w, 0),
                  child: const AppLogoSmall(width: 104, height: 44, centered: false),
                ),
              ),
            ),
            const _LanguageChipButton(),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              tooltip: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
              icon: Icon(
                Icons.refresh_rounded,
                size: AppSizes.navIconSize,
                color: AppColors.iconLight,
              ),
              onPressed: onRefresh,
            ),
            _NotificationButton(),
          ],
        ),
      ),
    );
  }
}

class _DashboardWelcome extends StatelessWidget {
  const _DashboardWelcome();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.employerDashboardWelcome.tr,
            style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Language switcher chip — shows full language name (हिंदी / English).
class _LanguageChipButton extends StatelessWidget {
  const _LanguageChipButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Get.toNamed(
          AppRoutes.language,
          arguments: {'fromApp': true},
        ),
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          constraints: BoxConstraints(minHeight: 34.h),
          margin: EdgeInsets.only(right: 2.w),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.language_rounded,
                size: 16.sp,
                color: AppColors.primary,
              ),
              SizedBox(width: 6.w),
              Obx(() {
                final isHindi = LanguageController.to.isHindi;
                return Text(
                  isHindi ? TKeys.hindi.tr : TKeys.english.tr,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.2,
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: AppSizes.appBarHeight,
          height: AppSizes.appBarHeight,
          child: Icon(icon, size: AppSizes.navIconSize, color: AppColors.iconLight),
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    NotificationsController? notifCtrl;
    if (Get.isRegistered<NotificationsController>()) {
      notifCtrl = Get.find<NotificationsController>();
    }
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(AppRoutes.notifications),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: AppSizes.navIconSize,
                color: AppColors.iconLight,
              ),
              if (notifCtrl != null)
                Positioned(
                  top: 5.r,
                  right: 5.r,
                  child: Obx(() {
                    final count = notifCtrl!.unreadCount;
                    if (count <= 0) return const SizedBox.shrink();
                    return Container(
                      constraints: BoxConstraints(minWidth: 16.r),
                      height: 16.r,
                      padding: EdgeInsets.symmetric(horizontal: 3.r),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Search bar ────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final DashboardController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 12.h),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Get.toNamed(AppRoutes.jobSearch),
                  child: Container(
                    height: 50.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: AppColors.cardShadowSoft,
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 14.w),
                        Icon(
                          Icons.search_rounded,
                          size: 21.sp,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            TKeys.searchJobsOrCityHint.tr,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textHintLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 8.w),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              GestureDetector(
                onTap: () => _JobFilterBottomSheet.show(context),
                child: Container(
                  height: 50.h,
                  width: 50.w,
                  decoration: BoxDecoration(
                    gradient: AppColors.ctaGradient,
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 22.sp,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          Obx(() {
            if (!controller.isFilterActive.value)
              return const SizedBox.shrink();
            return Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: controller.clearFilter,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.filter_alt_rounded,
                          size: 14.sp,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          TKeys.clear.tr,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.close_rounded,
                          size: 14.sp,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Home banner carousel (GET /banners?type=employer) ───────────────────────

class _HomeBannerCarousel extends StatefulWidget {
  final DashboardController controller;
  const _HomeBannerCarousel({required this.controller});

  @override
  State<_HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<_HomeBannerCarousel> {
  late final PageController _pageController;
  Timer? _autoPlayTimer;
  int _lastBannerCount = 0;
  bool _advancing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    widget.controller.onDashboardUserScroll = _interruptPageAnimation;
  }

  @override
  void dispose() {
    if (widget.controller.onDashboardUserScroll == _interruptPageAnimation) {
      widget.controller.onDashboardUserScroll = null;
    }
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  /// Stops an in-flight [PageController.animateToPage] so it cannot contend
  /// with the outer home fling (visible as screen shake on mid-range OEMs).
  void _interruptPageAnimation() {
    if (!_pageController.hasClients) return;
    final page = _pageController.page;
    if (page == null) return;
    // Already settled on a page — nothing to cancel.
    if ((page - page.round()).abs() < 0.001) return;
    _pageController.jumpToPage(page.round());
  }

  void _syncAutoPlay(int count) {
    if (count <= 1) {
      _autoPlayTimer?.cancel();
      _autoPlayTimer = null;
      _lastBannerCount = count;
      return;
    }
    // Keep an already running timer. Restart only when the banner count
    // changes or autoplay was stopped.
    if (_autoPlayTimer != null && count == _lastBannerCount) return;
    _lastBannerCount = count;
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          !_pageController.hasClients ||
          widget.controller.isBannerAutoPlayPaused) {
        return;
      }
      final pageCount = _lastBannerCount;
      if (pageCount <= 1) return;
      if (_advancing) return;
      final current = _pageController.page?.round() ??
          widget.controller.currentBannerIndex.value;
      final next = (current + 1) % pageCount;
      _advancing = true;
      _pageController
          .animateToPage(
            next,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
          )
          .whenComplete(() {
            _advancing = false;
          });
    });
  }

  Future<void> _openBanner(BannerModel banner) async {
    await openBannerLink(banner.redirectUrl);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Carousel uses the full available width; the card is inset by 16 dp.
        final cardW =
            constraints.maxWidth - (PromoBannerLayout.horizontalPadding * 2);
        return Obx(() {
          final ctrl = widget.controller;
          // Touch reactive fields so Obx rebuilds on banner updates.
          final loading = ctrl.isBannerLoading.value;
          final bannerList = List<BannerModel>.from(ctrl.banners);

          if (loading && bannerList.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                PromoBannerLayout.horizontalPadding,
                0,
                PromoBannerLayout.horizontalPadding,
                10,
              ),
              child: BannerLoadingCard(
                height: PromoBannerLayout.heightForWidth(
                  cardW,
                  PromoBannerLayout.employerAspect,
                ),
                indicatorColor: AppColors.primary,
              ),
            );
          }

          if (bannerList.isEmpty) {
            _syncAutoPlay(0);
            return const SizedBox.shrink();
          }

          _syncAutoPlay(bannerList.length);

          // Card height follows the real image ratio so admin artwork is
          // never cropped, on any device width.
          return BannerAspectBuilder(
            fallbackAspect: PromoBannerLayout.employerAspect,
            imageUrls: bannerList
                .map((b) => b.image ?? '')
                .where((u) => u.isNotEmpty)
                .toList(),
            builder: (context, aspect) => _buildCarousel(
              bannerList,
              PromoBannerLayout.heightForWidth(cardW, aspect),
            ),
          );
        });
      },
    );
  }

  Widget _buildCarousel(List<BannerModel> bannerList, double bannerH) {
    final ctrl = widget.controller;
    return Column(
      children: [
        SizedBox(
          height: bannerH,
          child:           PageView.builder(
            controller: _pageController,
            itemCount: bannerList.length,
            // Clamping avoids iOS-style bounce fighting the outer vertical fling.
            physics: EmployerScroll.horizontalPhysics,
            allowImplicitScrolling: false,
            padEnds: true,
            onPageChanged: (i) => ctrl.currentBannerIndex.value = i,
            itemBuilder: (context, index) {
              final banner = bannerList[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PromoBannerLayout.horizontalPadding,
                ),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(
                    PromoBannerLayout.borderRadius,
                  ),
                  clipBehavior: Clip.antiAlias,
                  elevation: 0,
                  child: InkWell(
                    onTap: () => _openBanner(banner),
                    child: _BannerImage(
                      banner: banner,
                      height: bannerH,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (bannerList.length > 1) ...[
          SizedBox(height: 10.h),
          Obx(() {
            final active = ctrl.currentBannerIndex.value;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                bannerList.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: EdgeInsets.symmetric(horizontal: 3.w),
                  width: i == active ? 16.w : 7.w,
                  height: 7.w,
                  decoration: BoxDecoration(
                    color:
                        i == active ? AppColors.primary : AppColors.borderLight,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
            );
          }),
        ],
        SizedBox(height: 6.h),
      ],
    );
  }
}

class _BannerImage extends StatelessWidget {
  final BannerModel banner;
  final double height;
  const _BannerImage({required this.banner, required this.height});

  @override
  Widget build(BuildContext context) {
    final image = banner.image;
    if (image != null && image.isNotEmpty) {
      // Show the full banner artwork so admin-cropped edges stay visible.
      return ColoredBox(
        color: Colors.white,
        child: CachedNetworkImage(
        imageUrl: image,
        width: double.infinity,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        // Medium is enough for banners and paints cheaper on mid-range GPUs.
        filterQuality: FilterQuality.medium,
        memCacheWidth: 1080,
        placeholder: (_, __) => BannerLoadingCard(
          height: height,
          indicatorColor: AppColors.primary,
        ),
        errorWidget:
            (_, __, ___) => _BannerPlaceholder(
              title: banner.title,
              subtitle: banner.subtitle,
              height: height,
            ),
        ),
      );
    }
    return _BannerPlaceholder(
      title: banner.title,
      subtitle: banner.subtitle,
      height: height,
    );
  }
}

class _BannerPlaceholder extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double height;
  const _BannerPlaceholder({
    required this.title,
    this.subtitle,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEBF3FF), Color(0xFFD6E8FF)],
        ),
      ),
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title.isNotEmpty ? title : 'OhoEnokri',
            style: AppTextStyles.heading4.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryLight,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              subtitle!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Hero greeting card ─────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final DashboardController controller;
  const _HeroCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final name = controller.displayName;
      final greeting = controller.greetingText;
      final logo = controller.companyLogo;
      final location = _locationText(controller.employerData);
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 4.h),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap:
              () => Get.to(
                () => const ProfileScreen(),
                binding: ProfileBinding(),
                transition: Transition.rightToLeft,
              ),
          child: Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(22.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.panelPurple.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                _Avatar(logo: logo, name: name),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        greeting,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        TKeys.heroEmployerTagline.tr,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        name,
                        style: AppTextStyles.heading3.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (location != null) ...[
                        SizedBox(height: 6.h),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              size: 13.sp,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            SizedBox(width: 3.w),
                            Flexible(
                              child: Text(
                                location,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TKeys.viewProfile.tr,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 2.w),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16.sp,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  String? _locationText(Map<String, dynamic>? data) {
    if (data == null) return null;
    String? nameOf(dynamic v) {
      if (v is Map) return v['name'] as String?;
      if (v is String && v.trim().isNotEmpty) return v;
      return null;
    }

    final city = nameOf(data['city']);
    final locality = nameOf(data['locality']);
    final parts = [locality, city].where((e) => e != null && e.isNotEmpty);
    if (parts.isEmpty) {
      final addr = data['address'] as String?;
      return (addr != null && addr.trim().isNotEmpty) ? addr.trim() : null;
    }
    return parts.join(', ');
  }
}

class _Avatar extends StatelessWidget {
  final String? logo;
  final String name;
  const _Avatar({required this.logo, required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'E';
    final fallback = CircleAvatar(
      radius: 26.r,
      backgroundColor: Colors.white.withValues(alpha: 0.22),
      child: Text(
        initial,
        style: AppTextStyles.heading3.copyWith(color: Colors.white),
      ),
    );
    if (logo == null || logo!.isEmpty) return fallback;
    return CircleAvatar(
      radius: 26.r,
      backgroundColor: Colors.white.withValues(alpha: 0.22),
      child: ClipOval(
        child: CachedNetworkImage(
          imageUrl: logo!,
          width: 52.r,
          height: 52.r,
          fit: BoxFit.cover,
          placeholder: (_, __) => fallback,
          errorWidget: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}

// ─── Post a new job banner ──────────────────────────────────────────────────

class _PostJobBanner extends StatelessWidget {
  const _PostJobBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 4.h),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20.r),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (Get.isRegistered<MainController>()) {
              Get.find<MainController>().openCreateJobSheet(context);
            }
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
            decoration: BoxDecoration(
              gradient: AppColors.ctaGradient,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TKeys.postNewJobTitle.tr,
                        style: AppTextStyles.heading4.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        TKeys.employerSectionPostJobDesc.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12.w),
                Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 26.sp,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Job On/Off feature tip ─────────────────────────────────────────────────

class _JobOnOffTipBanner extends StatelessWidget {
  const _JobOnOffTipBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 2.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: AppColors.activeStatus.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.activeStatus.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: AppColors.activeStatus.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.toggle_on_rounded,
                size: 28.sp,
                color: AppColors.activeStatus,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TKeys.jobOnOffTipTitle.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryLight,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    TKeys.jobOnOffTipSubtitle.tr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            // Mini visual of the switch so users recognize it on cards
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  TKeys.jobToggleHint.tr,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.activeStatus,
                  ),
                ),
                SizedBox(height: 4.h),
                Container(
                  width: 40.w,
                  height: 22.h,
                  decoration: BoxDecoration(
                    color: AppColors.activeStatus,
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  padding: EdgeInsets.all(2.w),
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 18.w,
                    height: 18.w,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Category strip (from filter options) ───────────────────────────────────

class _CategoryStrip extends StatefulWidget {
  final DashboardController controller;
  const _CategoryStrip({required this.controller});

  @override
  State<_CategoryStrip> createState() => _CategoryStripState();
}

class _CategoryStripState extends State<_CategoryStrip> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.filterOptions.value == null) {
      widget.controller.loadFilterOptions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final options = widget.controller.filterOptions.value;
      final categories = (options?['categories'] as List<dynamic>?) ?? [];
      if (categories.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 10.h),
            child: Text(
              TKeys.browseCategories.tr,
              style: AppTextStyles.heading4.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            height: 96.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: EmployerScroll.horizontalPhysics,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: categories.length,
              separatorBuilder: (_, __) => SizedBox(width: 12.w),
              itemBuilder: (_, i) {
                final cat = categories[i] as Map<String, dynamic>;
                return _CategoryCard(
                  name: (cat['name'] as String?) ?? '',
                  index: i,
                  onTap: () {
                    final id = cat['id'] as int?;
                    if (id != null) {
                      widget.controller.applyJobFilter(categoryId: id);
                    }
                  },
                );
              },
            ),
          ),
        ],
      );
    });
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final int index;
  final VoidCallback onTap;
  const _CategoryCard({
    required this.name,
    required this.index,
    required this.onTap,
  });

  static const _icons = [
    Icons.engineering_rounded,
    Icons.local_shipping_rounded,
    Icons.plumbing_rounded,
    Icons.electrical_services_rounded,
    Icons.school_rounded,
    Icons.calculate_rounded,
    Icons.badge_rounded,
    Icons.storefront_rounded,
    Icons.build_rounded,
    Icons.work_rounded,
  ];

  static const _tints = [
    Color(0xFF5B6EF5),
    Color(0xFF22A06B),
    Color(0xFFE6A817),
    Color(0xFFEF6C63),
    Color(0xFF7C3AED),
    Color(0xFF0EA5E9),
  ];

  @override
  Widget build(BuildContext context) {
    final tint = _tints[index % _tints.length];
    final icon = _icons[index % _icons.length];
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 76.w,
        child: Column(
          children: [
            Container(
              width: 58.w,
              height: 58.w,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Icon(icon, size: 26.sp, color: tint),
            ),
            SizedBox(height: 6.h),
            Text(
              name,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondaryLight,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeJobActivityBanner extends StatelessWidget {
  const _HomeJobActivityBanner({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final activity = controller.homeJobActivity.value;
      if (activity == null) return const SizedBox.shrink();

      final (icon, color) = switch (activity.stage) {
        JobActivityStage.applied => (Icons.person_add_alt_1_rounded, AppColors.secondary),
        JobActivityStage.shortlisted => (Icons.bookmark_added_outlined, AppColors.shortlistedStatus),
        JobActivityStage.hired => (Icons.verified_outlined, const Color(0xFF086654)),
      };
      final totals = {
        for (final stage in JobActivityStage.values)
          stage: controller.homeActivityCount(activity.jobId, stage),
      };
      const labels = {
        JobActivityStage.applied: TKeys.appliedCount,
        JobActivityStage.shortlisted: TKeys.shortlistedCount,
        JobActivityStage.hired: TKeys.hiredCount,
      };
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 8.h),
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: color.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
              side: BorderSide(color: color.withValues(alpha: 0.24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (!controller.dismissHomeJobActivity(activity)) return;
                Get.toNamed(
                  AppRoutes.jobDetail,
                  arguments: {
                    'jobId': activity.jobId,
                    'candidateTab': activity.stage.name,
                  },
                );
              },
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(12.w, 10.h, 4.w, 10.h),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(9.w),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(icon, size: 19.sp, color: Colors.white),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            TKeys.newJobActivity.tr,
                            style: AppTextStyles.labelSmall.copyWith(color: color),
                          ),
                          Wrap(
                            spacing: 10.w,
                            runSpacing: 2.h,
                            children: [
                              for (final entry in totals.entries)
                                if (entry.value > 0)
                                  Text(
                                    labels[entry.key]!.trParams({
                                      'count': '${entry.value}',
                                    }),
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: entry.key == activity.stage
                                          ? color
                                          : AppColors.textPrimaryLight,
                                    ),
                                  ),
                            ],
                          ),
                          if (activity.jobTitle.isNotEmpty)
                            Text(
                              activity.jobTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => controller.dismissHomeJobActivity(activity),
                      icon: Icon(Icons.close_rounded, color: color, size: 19.sp),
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

// ─── Stats grid ────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final DashboardController controller;
  const _StatsGrid({required this.controller});

  void _openJobsSubTab(int subTab) {
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().openJobsSubTab(subTab);
    }
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changeTab(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stats = controller.stats;
      final active = stats?.totalActiveJobs ?? 0;
      final inactive = stats?.totalInactiveJobs ?? 0;
      final requests = stats?.totalUserRequestedJobs ?? 0;
      final hired = stats?.totalHiredStaff ?? 0;

      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 4.h),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 560;
            final columns = wide ? 4 : 2;
            final spacing = 12.w;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            final cards = [
              _StatCard(
                value: '$active',
                label: TKeys.totalActiveJobs.tr,
                icon: Icons.work_outline_rounded,
                accent: const Color(0xFF5B6EF5),
                isCountLoading: controller.isActiveCountLoading.value,
                onTap: () => _openJobsSubTab(0),
              ),
              _StatCard(
                value: '$inactive',
                label: TKeys.inactiveJobs.tr,
                icon: Icons.work_off_outlined,
                accent: AppColors.primary,
                isCountLoading: controller.isInactiveCountLoading.value,
                onTap: () => _openJobsSubTab(1),
              ),
              _StatCard(
                value: '$requests',
                label: TKeys.jobRequests.tr,
                icon: Icons.person_search_outlined,
                accent: const Color(0xFFE6A817),
                isCountLoading: controller.isRequestsCountLoading.value,
                onTap: () => _openJobsSubTab(2),
              ),
              _StatCard(
                value: '$hired',
                label: TKeys.hiredCandidates.tr,
                icon: Icons.verified_outlined,
                accent: const Color(0xFF22A06B),
                isCountLoading: controller.isHiredCountLoading.value,
                onTap: () => _openJobsSubTab(3),
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in cards)
                  SizedBox(width: itemWidth, child: card),
              ],
            );
          },
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color accent;
  final bool isCountLoading;
  final VoidCallback? onTap;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.accent,
    this.isCountLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18.r),
      side: const BorderSide(color: AppColors.borderLight),
    );
    return Material(
      color: AppColors.cardLight,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(icon, size: 19.sp, color: accent),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                height: 28.h,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: isCountLoading
                      ? SizedBox(
                          width: 18.w,
                          height: 18.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: accent,
                          ),
                        )
                      : Text(
                          value,
                          style: TextStyle(
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimaryLight,
                            height: 1.1,
                          ),
                        ),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondaryLight,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Active / Inactive jobs section header ────────────────────────────────

class _ActiveJobsHeader extends StatelessWidget {
  final DashboardController controller;
  const _ActiveJobsHeader({required this.controller});

  void _openAllJobs() {
    final subTab = controller.homeJobsTab.value == 'inactive' ? 1 : 0;
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().openJobsSubTab(subTab);
    }
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changeTab(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                TKeys.myJobs.tr,
                style: AppTextStyles.heading4.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Obx(() {
                if (controller.displayedHomeJobs.isEmpty) {
                  return const SizedBox.shrink();
                }
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _openAllJobs,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TKeys.seeMore.tr,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18.sp,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
          SizedBox(height: 12.h),
          Obx(() {
            final tab = controller.homeJobsTab.value;
            return Row(
              children: [
                Expanded(
                  child: _HomeJobsTabChip(
                    label: TKeys.activeJobs.tr,
                    icon: Icons.toggle_on_rounded,
                    selected: tab == 'active',
                    color: AppColors.activeStatus,
                    onTap: () => controller.setHomeJobsTab('active'),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _HomeJobsTabChip(
                    label: TKeys.inactiveJobs.tr,
                    icon: Icons.toggle_off_rounded,
                    selected: tab == 'inactive',
                    color: AppColors.textSecondaryLight,
                    onTap: () => controller.setHomeJobsTab('inactive'),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _HomeJobsTabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _HomeJobsTabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? color : AppColors.borderLight,
            width: selected ? 1.5 : 1,
          ),
          boxShadow:
              selected
                  ? null
                  : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20.sp,
              color: selected ? color : AppColors.textHintLight,
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? color : AppColors.textSecondaryLight,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Jobs sliver ───────────────────────────────────────────────────────────

class _JobsSliver extends StatefulWidget {
  final DashboardController controller;
  const _JobsSliver({required this.controller});

  @override
  State<_JobsSliver> createState() => _JobsSliverState();
}

class _JobsSliverState extends State<_JobsSliver> {
  static const int _homeJobsLimit = 3;
  int _visibleCount = _homeJobsLimit;
  bool _loadingMore = false;
  String _tab = 'active';

  DashboardController get controller => widget.controller;

  void _openAllJobs() {
    final subTab = controller.homeJobsTab.value == 'inactive' ? 1 : 0;
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().openJobsSubTab(subTab);
    }
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changeTab(1);
    }
  }

  Future<void> _loadMoreJobs() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      if (controller.displayedHomeJobs.length <= _visibleCount &&
          controller.hasNextPage) {
        await controller.loadMore();
      }
      if (!mounted) return;
      setState(() => _visibleCount += _homeJobsLimit);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tab = controller.homeJobsTab.value;
      if (tab != _tab) {
        _tab = tab;
        _visibleCount = _homeJobsLimit;
      }
      final allJobs = controller.displayedHomeJobs;
      final jobs = allJobs.take(_visibleCount).toList();
      final hasMore =
          allJobs.length > _visibleCount || controller.hasNextPage;
      final loadingJobs = controller.isHomeJobsLoading.value;

      if ((controller.isLoading || loadingJobs) && allJobs.isEmpty) {
        return SliverToBoxAdapter(
          child: Column(
            children: List.generate(
              3,
              (_) => Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
                child: ShimmerLoader(height: 160, borderRadius: 18),
              ),
            ),
          ),
        );
      }
      if (controller.isError && allJobs.isEmpty) {
        return SliverToBoxAdapter(
          child: AppErrorWidget(
            message: controller.errorMessage,
            onRetry: () {
              if (tab == 'inactive') {
                controller.loadInactiveJobs();
              } else {
                controller.loadDashboard();
              }
            },
          ),
        );
      }
      if (allJobs.isEmpty) {
        return SliverToBoxAdapter(
          child: EmptyStateWidget(
            title: tab == 'inactive' ? null : TKeys.emptyNoJobsPostedTitle.tr,
            message: tab == 'inactive'
                ? TKeys.noInactiveJobsYet.tr
                : TKeys.emptyNoJobsPostedMsg.tr,
            icon: tab == 'inactive'
                ? Icons.toggle_off_outlined
                : Icons.work_outline_rounded,
            buttonLabel: tab == 'inactive' ? null : TKeys.postJobCta.tr,
            onButtonPressed: tab == 'inactive'
                ? null
                : () {
                    if (Get.isRegistered<MainController>()) {
                      Get.find<MainController>().openCreateJobSheet(context);
                    }
                  },
          ),
        );
      }

      // Fixed Column (max 3 cards) — avoids SliverList scroll-extent assertion
      // when Obx rebuilds child counts during layout.
      return SliverToBoxAdapter(
        child: RepaintBoundary(
          child: Column(
          children: [
            for (int index = 0; index < jobs.length; index++)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
                child: GestureDetector(
                  onTap:
                      () => Get.toNamed(
                        AppRoutes.jobDetail,
                        arguments: {
                          'jobId': (jobs[index]['id'] ?? '').toString(),
                          'preview': jobs[index],
                        },
                      )?.then((_) {
                        if (controller.homeJobsTab.value == 'inactive') {
                          controller.loadInactiveJobs();
                        } else {
                          controller.loadDashboard(showLoading: false);
                        }
                      }),
                  child: _DashboardJobCard(
                    job: jobs[index],
                    controller: controller,
                    onEdit: () {
                      Get.toNamed(
                        AppRoutes.editJob,
                        arguments: jobs[index],
                      )?.then((_) {
                        if (controller.homeJobsTab.value == 'inactive') {
                          controller.loadInactiveJobs();
                        } else {
                          controller.loadDashboard(showLoading: false);
                        }
                      });
                    },
                    onToggle: () {
                      final job = jobs[index];
                      final id = (job['id'] ?? '').toString();
                      final isActive = JobModel.isActiveFromMap(job);
                      controller.toggleJobStatus(id, isActive);
                    },
                    onDuplicate: () {
                      final id = (jobs[index]['id'] ?? '').toString();
                      controller.duplicateJob(id);
                    },
                  ),
                ),
              ),
            if (hasMore)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
                child: _loadingMore
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : EmployerLoadMoreButton(onPressed: _loadMoreJobs),
              ),
            if (allJobs.length > _homeJobsLimit)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                child: GestureDetector(
                  onTap: _openAllJobs,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          TKeys.seeMore.tr,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16.sp,
                          color: AppColors.primary,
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
    });
  }
}

// ─── Dashboard job card ────────────────────────────────────────────────────

class _DashboardJobCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final DashboardController controller;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDuplicate;
  const _DashboardJobCard({
    required this.job,
    required this.controller,
    required this.onEdit,
    required this.onToggle,
    required this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    final title = job['title'] as String? ?? TKeys.untitled.tr;
    final categoryTag = job['category_tag'] as String?;
    final categoryParent = job['category_name_parent'] as String?;
    final categoryLabel =
        ((categoryTag ?? categoryParent ?? '') as String).isNotEmpty
            ? (categoryTag ?? categoryParent)!.toUpperCase()
            : null;
    final isActive = JobModel.isActiveFromMap(job);
    final canToggle = JobModel.canToggleActiveStatusFromMap(job);
    final isClosed = JobModel.isPermanentlyClosedFromMap(job);
    final statusText = JobModel.postingStatusLabel(
      JobModel.postingStatusFromMap(job) ?? 'inactive',
    );
    final statusColor = isClosed
        ? AppColors.error
        : (isActive ? AppColors.activeStatus : AppColors.inactiveStatus);
    final location =
        job['location_display'] as String? ?? job['location'] as String? ?? '';
    final salary =
        job['salary_display'] as String? ??
        job['salary_range'] as String? ??
        job['salary'] as String? ??
        '';
    final companyLogo = job['company_logo'] as String?;
    final companyName = job['company_name'] as String? ?? '';
    final displayDate = job['display_date'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: AppColors.cardShadow,
      ),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardStatusRow(
            content: categoryLabel == null
                ? const SizedBox.shrink()
                : Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    categoryLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.secondary,
                      fontSize: 10.sp,
                      letterSpacing: 0.3,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            status: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                statusText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 10.sp,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompanyLogo(logo: companyLogo, name: companyName),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.sp,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (companyName.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        companyName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (salary.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Row(
              children: [
                Icon(
                  Icons.currency_rupee_rounded,
                  size: 14.sp,
                  color: AppColors.primary,
                ),
                SizedBox(width: 2.w),
                Flexible(
                  child: Text(
                    salary,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (displayDate != null || location.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 12.w,
              runSpacing: 6.h,
              children: [
                if (displayDate != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12.sp,
                        color: AppColors.textHintLight,
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          displayDate,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textHintLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (location.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 13.sp,
                        color: AppColors.textHintLight,
                      ),
                      SizedBox(width: 3.w),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 180.w),
                        child: Text(
                          location,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textHintLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          Obx(() => JobPipelineSummary(
            job: job,
            shortlistState: controller.shortlists,
            hiredCount: controller.homeHiredCountFor(job),
          )),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Divider(height: 1, color: AppColors.borderLight),
          ),
          Row(
            children: [
              _ActionIconBox(
                icon: Icons.edit_outlined,
                color: AppColors.primary,
                onTap: onEdit,
              ),
              SizedBox(width: 8.w),
              _ActionIconBox(
                icon: Icons.copy_outlined,
                color: AppColors.secondary,
                bg: AppColors.secondaryLight.withValues(alpha: 0.4),
                onTap: onDuplicate,
              ),
              SizedBox(width: 8.w),
              if (canToggle)
                GestureDetector(
                  onTap: onToggle,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            TKeys.jobToggleHint.tr,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color:
                                  isActive
                                      ? AppColors.activeStatus
                                      : AppColors.inactiveStatus,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            isActive
                                ? TKeys.jobActive.tr
                                : TKeys.jobInactive.tr,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 9.sp,
                              color:
                                  isActive
                                      ? AppColors.activeStatus
                                      : AppColors.inactiveStatus,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: 8.w),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 42.w,
                        height: 24.h,
                        decoration: BoxDecoration(
                          color:
                              isActive
                                  ? AppColors.activeStatus
                                  : AppColors.inactiveStatus,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.all(2.w),
                        alignment:
                            isActive
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                        child: Container(
                          width: 20.w,
                          height: 20.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? bg;
  final VoidCallback onTap;

  const _ActionIconBox({
    required this.icon,
    required this.color,
    required this.onTap,
    this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: bg ?? color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Icon(icon, size: 17.sp, color: color),
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? logo;
  final String name;
  const _CompanyLogo({required this.logo, required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'C';
    final fallback = Container(
      width: 46.w,
      height: 46.w,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B61FF), Color(0xFF3B8BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12.r),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: 16.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (logo == null || logo!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: CachedNetworkImage(
        imageUrl: logo!,
        width: 46.w,
        height: 46.w,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}

// ─── Subscription promo ─────────────────────────────────────────────────────

class _PromoSubscription extends StatelessWidget {
  const _PromoSubscription();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 4.h),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20.r),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(AppRoutes.subscription),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 18.h),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.panelPurple.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 24.sp,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TKeys.promoTitle.tr,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        TKeys.promoSubtitle.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10.w),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22.sp,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Dashboard section guide ────────────────────────────────────────────────

class _DashboardSectionsGuide extends StatelessWidget {
  const _DashboardSectionsGuide();

  @override
  Widget build(BuildContext context) {
    final sections = [
      (TKeys.employerSectionPostJob.tr, TKeys.employerSectionPostJobDesc.tr),
      (TKeys.employerSectionMyJobs.tr, TKeys.employerSectionMyJobsDesc.tr),
      (TKeys.employerSectionApplications.tr, TKeys.employerSectionApplicationsDesc.tr),
      (TKeys.employerSectionCandidates.tr, TKeys.employerSectionCandidatesDesc.tr),
      (TKeys.employerSectionProfile.tr, TKeys.employerSectionProfileDesc.tr),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final section in sections) ...[
            Text(
              section.$1,
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryLight,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              section.$2,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryLight,
                height: 1.35,
              ),
            ),
            SizedBox(height: 10.h),
          ],
        ],
      ),
    );
  }
}

// ─── Quick access ───────────────────────────────────────────────────────────

class _QuickAccess extends StatelessWidget {
  const _QuickAccess();

  @override
  Widget build(BuildContext context) {
    final items = <_QuickItem>[
      _QuickItem(
        icon: Icons.location_on_outlined,
        label: TKeys.jobRequests.tr,
        color: const Color(0xFF5B6EF5),
        onTap: () {
          if (Get.isRegistered<JobsController>()) {
            Get.find<JobsController>().openJobsSubTab(2);
          }
          if (Get.isRegistered<MainController>()) {
            Get.find<MainController>().changeTab(1);
          }
        },
      ),
      _QuickItem(
        icon: Icons.work_outline_rounded,
        label: TKeys.myJobs.tr,
        color: AppColors.primary,
        onTap: () {
          if (Get.isRegistered<MainController>()) {
            Get.find<MainController>().changeTab(1);
          }
        },
      ),
      _QuickItem(
        icon: Icons.notifications_none_rounded,
        label: TKeys.notifications.tr,
        color: const Color(0xFFE6A817),
        onTap: () => Get.toNamed(AppRoutes.notifications),
      ),
      _QuickItem(
        icon: Icons.bookmark_border_rounded,
        label: TKeys.savedCandidates.tr,
        color: const Color(0xFF22A06B),
        onTap: () => Get.toNamed(AppRoutes.savedCandidates),
      ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 22.h, 16.w, 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.quickAccess.tr,
            style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 12.h),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) SizedBox(width: 12.w),
                  Expanded(child: _QuickActionCard(item: items[i])),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  _QuickItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class _QuickActionCard extends StatelessWidget {
  final _QuickItem item;
  const _QuickActionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16.r),
      side: const BorderSide(color: AppColors.borderLight),
    );
    return Material(
      color: AppColors.cardLight,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        customBorder: shape,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 6.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(item.icon, size: 21.sp, color: item.color),
              ),
              SizedBox(height: 8.h),
              Text(
                item.label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondaryLight,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Near By Location (job requests) ────────────────────────────────────────

class _NearbyLocationSection extends StatefulWidget {
  const _NearbyLocationSection();

  @override
  State<_NearbyLocationSection> createState() => _NearbyLocationSectionState();
}

class _NearbyLocationSectionState extends State<_NearbyLocationSection> {
  JobRequestsController? _ctrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Get.isRegistered<JobRequestsController>()) return;
      _ctrl = Get.find<JobRequestsController>();
      _ctrl!.ensureLoaded();
      if (mounted) setState(() {});
    });
  }

  void _openJobsRequestsTab() {
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().openJobsSubTab(2);
    }
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changeTab(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _ctrl;
    if (ctrl == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 4.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              TKeys.jobRequests.tr,
              style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 12.h),
            ShimmerLoader(height: 120.h, borderRadius: 14),
          ],
        ),
      );
    }

    return Obx(() {
      final items = ctrl.requests.take(3).toList();
      final showSeeMore = ctrl.requests.length > 3;

      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 4.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TKeys.jobRequests.tr,
                        style: AppTextStyles.heading4
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        TKeys.jobRequestsSubtitle.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showSeeMore || ctrl.requests.isNotEmpty)
                  GestureDetector(
                    onTap: _openJobsRequestsTab,
                    child: Text(
                      TKeys.seeMore.tr,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            if (ctrl.isLoading && ctrl.requests.isEmpty)
              ...List.generate(
                2,
                (i) => Padding(
                  padding: EdgeInsets.only(bottom: i == 1 ? 0 : 12.h),
                  child: ShimmerLoader(height: 120.h, borderRadius: 14),
                ),
              )
            else if (ctrl.isError && ctrl.requests.isEmpty)
              AppErrorWidget(
                message: ctrl.errorMessage,
                onRetry: () => ctrl.loadRequests(),
              )
            else if (ctrl.requests.isEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 28.h, horizontal: 16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 36.sp,
                      color: AppColors.textHintLight,
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      TKeys.noJobRequests.tr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...List.generate(items.length, (i) {
                final item = items[i];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: i == items.length - 1 ? 0 : 12.h,
                  ),
                  child: GestureDetector(
                    onTap: () async {
                      await Get.toNamed(
                        AppRoutes.jobRequestDetail,
                        arguments: {
                          'id': item.id,
                          'preview': item,
                        },
                      );
                      ctrl.loadRequests(refresh: true, showLoading: false);
                    },
                    child: JobRequestCardWidget(request: item),
                  ),
                );
              }),
          ],
        ),
      );
    });
  }
}

// ─── Home About section (GET /employer/features) ─────────────────────────────

class _HomeAboutSection extends StatelessWidget {
  final DashboardController controller;
  const _HomeAboutSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      // Rebuild when app language flips so Hindi/English copy stays correct.
      if (Get.isRegistered<LanguageController>()) {
        final _ = LanguageController.to.locale.languageCode;
      }

      final about = controller.employerAbout.value;
      final title =
          (about?.title.isNotEmpty == true)
              ? about!.title
              : TKeys.aboutHeaderTitle.tr;
      final subtitle =
          (about?.subtitle.isNotEmpty == true)
              ? about!.subtitle
              : TKeys.aboutTagline.tr;
      final description =
          (about?.description.isNotEmpty == true)
              ? about!.description
              : TKeys.aboutUsBody.tr;
      final features =
          (about?.features ?? const <EmployerFeatureItem>[]).take(3).toList();

      final featureWidgets =
          features.isNotEmpty
              ? [
                for (final f in features)
                  _HomeAboutFeature(
                    isDark: isDark,
                    icon: f.materialIcon,
                    imageUrl: f.hasImage ? f.image : null,
                    color: f.color,
                    title: f.title,
                    desc: f.description,
                  ),
              ]
              : [
                _HomeAboutFeature(
                  isDark: isDark,
                  icon: Icons.verified_outlined,
                  color: AppColors.primary,
                  title: TKeys.featureVerifiedTitle.tr,
                  desc: TKeys.featureVerifiedDesc.tr,
                ),
                _HomeAboutFeature(
                  isDark: isDark,
                  icon: Icons.people_alt_outlined,
                  color: AppColors.secondary,
                  title: TKeys.featureManageTitle.tr,
                  desc: TKeys.featureManageDesc.tr,
                ),
                _HomeAboutFeature(
                  isDark: isDark,
                  icon: Icons.shield_outlined,
                  color: AppColors.activeStatus,
                  title: TKeys.featureSecureTitle.tr,
                  desc: TKeys.featureSecureDesc.tr,
                ),
              ];

      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 22.h, 16.w, 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    TKeys.aboutUs.tr,
                    softWrap: true,
                    style: AppTextStyles.heading4.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Get.toNamed(AppRoutes.about),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TKeys.readMore.tr,
                        softWrap: true,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18.sp,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.aboutPeach,
                borderRadius: BorderRadius.circular(22.r),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Always stack header — avoids title/subtitle clip on HI/EN.
                  AppLogoSmall(width: 110, centered: false),
                  SizedBox(height: 12.h),
                  Text(
                    title,
                    softWrap: true,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color:
                          isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    softWrap: true,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    description,
                    softWrap: true,
                    style: AppTextStyles.bodySmall.copyWith(
                      color:
                          isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                      height: 1.55,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  // Vertical list — never clips Hindi/English feature copy.
                  Column(
                    children: [
                      for (int i = 0; i < featureWidgets.length; i++) ...[
                        if (i > 0) SizedBox(height: 8.h),
                        featureWidgets[i],
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _HomeAboutFeature extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String? imageUrl;
  final Color color;
  final String title;
  final String desc;

  const _HomeAboutFeature({
    required this.isDark,
    required this.icon,
    this.imageUrl,
    required this.color,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 12.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            clipBehavior: Clip.antiAlias,
            child:
                imageUrl != null
                    ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget:
                          (_, __, ___) => Icon(icon, size: 18.sp, color: color),
                    )
                    : Icon(icon, size: 18.sp, color: color),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color:
                        isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  desc,
                  softWrap: true,
                  style: AppTextStyles.caption.copyWith(
                    color:
                        isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── More drawer ────────────────────────────────────────────────────────────

class _DrawerMore extends StatelessWidget {
  const _DrawerMore();

  static void _confirmLogout(BuildContext context) {
    Navigator.of(context).pop(); // close drawer first
    Get.dialog(
      AlertDialog(
        title: Text(TKeys.logout.tr, style: AppTextStyles.heading4),
        content: Text(TKeys.logoutMessage.tr, style: AppTextStyles.bodyMedium),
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
              FocusManager.instance.primaryFocus?.unfocus();
              AppPreferences.clearAll();
              SessionManager.logoutEmployer();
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 8.h),
              Center(
                child: Text(
                  TKeys.more.tr,
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              _DrawerItem(
                label: TKeys.aboutUs.tr,
                onTap: () {
                  Navigator.of(context).pop();
                  Get.toNamed(AppRoutes.about);
                },
              ),
              _DrawerItem(
                label: TKeys.privacyPolicy.tr,
                onTap: () {
                  Navigator.of(context).pop();
                  SettingsController.to.openPage('privacy_policy');
                },
              ),
              _DrawerItem(
                label: TKeys.termsConditions.tr,
                onTap: () {
                  Navigator.of(context).pop();
                  SettingsController.to.openPage('terms_and_conditions');
                },
              ),
              SizedBox(height: 12.h),
              InkWell(
                onTap: () => _confirmLogout(context),
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  child: Row(
                    children: [
                      Icon(
                        Icons.power_settings_new_rounded,
                        color: AppColors.error,
                        size: 22.sp,
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        TKeys.logout.tr,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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

class _DrawerItem extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DrawerItem({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
            Icon(
              Icons.chevron_right_rounded,
              size: 20.sp,
              color: AppColors.textHintLight,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Job Filter Bottom Sheet ───────────────────────────────────────────────

class _JobFilterBottomSheet extends StatefulWidget {
  const _JobFilterBottomSheet();

  static Future<void> show(BuildContext context) async {
    final ctrl = Get.find<DashboardController>();
    // Load options if not already loaded
    if (ctrl.filterOptions.value == null) {
      await ctrl.loadFilterOptions();
    }
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _JobFilterBottomSheet(),
    );
  }

  @override
  State<_JobFilterBottomSheet> createState() => _JobFilterBottomSheetState();
}

class _JobFilterBottomSheetState extends State<_JobFilterBottomSheet> {
  final _locationCtrl = TextEditingController();
  final _minSalaryCtrl = TextEditingController();
  final _maxSalaryCtrl = TextEditingController();
  int? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _selectedJobType;

  @override
  void dispose() {
    _locationCtrl.dispose();
    _minSalaryCtrl.dispose();
    _maxSalaryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DashboardController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : Colors.white;

    return Obx(() {
      final options = ctrl.filterOptions.value ?? {};
      final categories = (options['categories'] as List<dynamic>?) ?? [];

      return Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        padding: EdgeInsets.only(
          left: 20.w,
          right: 20.w,
          top: 20.h,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ──────────────────────────────────────
              Row(
                children: [
                  Text(
                    TKeys.applyFilterTitle.tr,
                    style: AppTextStyles.heading4.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32.r,
                      height: 32.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderLight),
                        color:
                            isDark
                                ? AppColors.surfaceDark
                                : const Color(0xFFF5F5F5),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18.sp,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),

              // ── Location ────────────────────────────────────
              Text(
                TKeys.location.tr,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8.h),
              TextField(
                controller: _locationCtrl,
                style: AppTextStyles.bodyMedium,
                decoration: InputDecoration(
                  hintText: TKeys.city.tr,
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textHintLight,
                  ),
                  suffixIcon: Icon(
                    Icons.location_on_outlined,
                    size: 20.sp,
                    color: AppColors.textHintLight,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: AppColors.borderLight),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: AppColors.borderLight),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // ── Preferred Job Category ───────────────────────
              Text(
                TKeys.preferredJobCategory.tr,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8.h),
              GestureDetector(
                onTap:
                    categories.isEmpty
                        ? null
                        : () => _showCategoryPicker(context, categories),
                child: Container(
                  height: 48.h,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.borderLight),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedCategoryName ?? TKeys.select.tr,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color:
                                _selectedCategoryName == null
                                    ? AppColors.textHintLight
                                    : null,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20.sp,
                        color: AppColors.textHintLight,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // ── Salary range ────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TKeys.salaryMin.tr,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 11.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        TextField(
                          controller: _minSalaryCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTextStyles.bodyMedium,
                          decoration: InputDecoration(
                            hintText: TKeys.enter.tr,
                            hintStyle: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textHintLight,
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 12.h,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TKeys.salaryMax.tr,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 11.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        TextField(
                          controller: _maxSalaryCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTextStyles.bodyMedium,
                          decoration: InputDecoration(
                            hintText: TKeys.enter.tr,
                            hintStyle: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textHintLight,
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 12.h,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.r),
                              borderSide: BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // ── Job Type ────────────────────────────────────
              Text(
                TKeys.jobType.tr,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 10.w,
                children: [
                  _JobTypeChip(
                    label: TKeys.fullTime.tr,
                    value: 'full_time',
                    selected: _selectedJobType == 'full_time',
                    onTap:
                        () => setState(
                          () =>
                              _selectedJobType =
                                  _selectedJobType == 'full_time'
                                      ? null
                                      : 'full_time',
                        ),
                  ),
                  _JobTypeChip(
                    label: TKeys.partTime.tr,
                    value: 'part_time',
                    selected: _selectedJobType == 'part_time',
                    onTap:
                        () => setState(
                          () =>
                              _selectedJobType =
                                  _selectedJobType == 'part_time'
                                      ? null
                                      : 'part_time',
                        ),
                  ),
                ],
              ),
              SizedBox(height: 24.h),

              // ── Apply Filter button ─────────────────────────
              SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: () async {
                    final min = int.tryParse(_minSalaryCtrl.text.trim());
                    final max = int.tryParse(_maxSalaryCtrl.text.trim());
                    Navigator.of(context).pop();
                    await ctrl.applyJobFilter(
                      location:
                          _locationCtrl.text.trim().isEmpty
                              ? null
                              : _locationCtrl.text.trim(),
                      categoryId: _selectedCategoryId,
                      minSalary: min,
                      maxSalary: max,
                      jobType: _selectedJobType,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(double.infinity, 50.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.applyFilterTitle.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showCategoryPicker(BuildContext context, List<dynamic> categories) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark ? AppColors.surfaceDark : Colors.white;
        final items = <Map<String, dynamic>>[];
        for (final c in categories) {
          final cat = c as Map<String, dynamic>;
          // Parent category
          items.add({'id': cat['id'], 'name': cat['name'], 'is_sub': false});
          // Subcategories
          for (final s in (cat['subcategories'] as List<dynamic>? ?? [])) {
            final sub = s as Map<String, dynamic>;
            items.add({
              'id': sub['id'],
              'name': '  › ${sub['name']}',
              'is_sub': true,
            });
          }
        }
        return Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: Column(
            children: [
              Text(
                TKeys.selectCategory.tr,
                style: AppTextStyles.heading4.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12.h),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder:
                      (_, __) =>
                          Divider(height: 1, color: AppColors.borderLight),
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final isSub = item['is_sub'] as bool;
                    return ListTile(
                      dense: true,
                      title: Text(
                        item['name'] as String,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: isSub ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedCategoryId = item['id'] as int?;
                          _selectedCategoryName =
                              (item['name'] as String).trim();
                        });
                        Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JobTypeChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;
  const _JobTypeChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.borderLight,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: selected ? Colors.white : AppColors.textPrimaryLight,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
