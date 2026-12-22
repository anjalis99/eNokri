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
      drawer: _DrawerMore(controller: controller),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            ColoredBox(
              color: AppColors.cardLight,
              child: SafeArea(
                bottom: false,
                child: const _DashboardHeader(),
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
                          child: _DashboardWelcome(
                            onRefresh: () => _refreshKey.currentState?.show(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _HeroCard(controller: controller),
                        ),
                        const SliverToBoxAdapter(child: _PostJobBanner()),
                        SliverToBoxAdapter(
                          child: _StatsGrid(controller: controller),
                        ),
                        SliverToBoxAdapter(
                          child: _ActiveJobsHeader(controller: controller),
                        ),
                        _JobsSliver(controller: controller),
                        const SliverToBoxAdapter(child: _QuickAccess()),
                        const SliverToBoxAdapter(child: _NearbyLocationSection()),
                        const SliverToBoxAdapter(child: _PromoSubscription()),
                        SliverToBoxAdapter(
                          child: RepaintBoundary(
                            child: _HomeBannerCarousel(controller: controller),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _HomeAboutSection(controller: controller),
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
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
        child: Row(
          children: [
            Builder(
              builder: (drawerContext) => IconButton(
                tooltip: TKeys.more.tr,
                icon: const Icon(Icons.menu_rounded, color: AppColors.iconLight),
                onPressed: () => Scaffold.of(drawerContext).openDrawer(),
              ),
            ),
            const Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppLogoSmall(
                  width: 116,
                  height: 48,
                  centered: false,
                  alignment: AlignmentDirectional.centerStart,
                ),
              ),
            ),
            const _LanguageChipButton(),
            const SizedBox(width: 2),
            _NotificationButton(),
          ],
        ),
      ),
    );
  }
}

class _DashboardWelcome extends StatelessWidget {
  final VoidCallback onRefresh;

  const _DashboardWelcome({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                TKeys.employerDashboardWelcome.tr,
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: TKeys.refreshDashboard.tr,
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

class _LanguageChipButton extends StatelessWidget {
  const _LanguageChipButton();

  static const _english = Locale('en', 'US');
  static const _hindi = Locale('hi', 'IN');

  @override
  Widget build(BuildContext context) {
    final language = LanguageController.to;
    final compact = MediaQuery.sizeOf(context).width < 350 ||
        MediaQuery.textScalerOf(context).scale(13) > 20;

    return Obx(() {
      final selected = language.isHindi ? _hindi : _english;
      final englishLabel = TKeys.english.tr;
      final hindiLabel = TKeys.hindi.tr;
      return PopupMenuButton<Locale>(
        tooltip: TKeys.language.tr,
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (locale) {
          if (locale == selected) return;
          unawaited(language.changeLanguage(locale.languageCode, locale.countryCode!));
        },
        itemBuilder: (context) => [
          CheckedPopupMenuItem(
            value: _english,
            checked: selected == _english,
            child: Text(englishLabel),
          ),
          CheckedPopupMenuItem(
            value: _hindi,
            checked: selected == _hindi,
            child: Text(hindiLabel),
          ),
        ],
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.language_rounded, size: 18, color: AppColors.secondary),
              if (!compact) ...[
                const SizedBox(width: 5),
                Text(
                  selected == _hindi ? hindiLabel : englishLabel,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const Icon(Icons.arrow_drop_down_rounded, size: 18, color: AppColors.secondary),
            ],
          ),
        ),
      );
    });
  }
}

class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final notifications = Get.isRegistered<NotificationsController>()
        ? Get.find<NotificationsController>()
        : null;
    const icon = Icon(Icons.notifications_none_rounded, color: AppColors.iconLight);
    return IconButton(
      tooltip: TKeys.notifications.tr,
      onPressed: () => Get.toNamed(AppRoutes.notifications),
      icon: notifications == null
          ? icon
          : Obx(() {
              final count = notifications.unreadCount;
              return Badge(
                isLabelVisible: count > 0,
                backgroundColor: AppColors.primaryDark,
                label: Text(count > 9 ? '9+' : '$count'),
                child: icon,
              );
            }),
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

  static void openProfile() {
    Get.to(
      () => const ProfileScreen(),
      binding: ProfileBinding(),
      transition: Transition.rightToLeft,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final name = controller.displayName;
      final location = locationText(controller.employerData);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Material(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: openProfile,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _Avatar(logo: controller.companyLogo, name: name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.greetingText,
                          style: AppTextStyles.bodySmall.copyWith(color: Colors.white70),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.heading4.copyWith(color: Colors.white),
                        ),
                        if (location != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            location,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(color: Colors.white70),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: TKeys.viewProfile.tr,
                    child: const Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  static String? locationText(Map<String, dynamic>? data) {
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: FilledButton.icon(
        onPressed: Get.isRegistered<MainController>()
            ? () => MainController.to.openCreateJobSheet(context)
            : null,
        icon: const Icon(Icons.add_rounded),
        label: Text(TKeys.postNewJobTitle.tr, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
      JobsController.to.openJobsSubTab(subTab);
    }
    if (Get.isRegistered<MainController>()) MainController.to.changeTab(1);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stats = controller.stats;
      final metrics = [
        (
          stats?.totalActiveJobs ?? 0,
          TKeys.totalActiveJobs.tr,
          Icons.business_center_rounded,
          AppColors.secondary,
          controller.isActiveCountLoading.value,
        ),
        (
          stats?.totalInactiveJobs ?? 0,
          TKeys.inactiveJobs.tr,
          Icons.pause_circle_filled_rounded,
          AppColors.iconLight,
          controller.isInactiveCountLoading.value,
        ),
        (
          stats?.totalUserRequestedJobs ?? 0,
          TKeys.jobRequests.tr,
          Icons.groups_rounded,
          AppColors.primaryDark,
          controller.isRequestsCountLoading.value,
        ),
        (
          stats?.totalHiredStaff ?? 0,
          TKeys.hiredCandidates.tr,
          Icons.how_to_reg_rounded,
          AppColors.success,
          controller.isHiredCountLoading.value,
        ),
      ];
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DashboardSectionTitle(TKeys.dashboard.tr),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 12.0;
                final scaler = MediaQuery.textScalerOf(context);
                final largeText = scaler.scale(13) >= 24;
                final available = constraints.maxWidth;
                final int columns;
                if (available >= (largeText ? 710 : 600)) {
                  columns = 4;
                } else if (available >= (largeText ? 312 : 260)) {
                  columns = 2;
                } else {
                  columns = 1;
                }
                final width = (available - gap * (columns - 1)) / columns;
                final labelStyle = DefaultTextStyle.of(context).style.merge(
                  const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryLight,
                  ),
                );
                // Reserve the same label space on every card without truncating
                // longer translations or increasing the height of short labels.
                final labelPainter = TextPainter(
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                  locale: Localizations.maybeLocaleOf(context),
                );
                var labelHeight = 0.0;
                for (final (_, label, _, _, _) in metrics) {
                  labelPainter.text = TextSpan(text: label, style: labelStyle);
                  labelPainter.layout(maxWidth: width - 2 * _StatCard.padding);
                  if (labelPainter.height > labelHeight) {
                    labelHeight = labelPainter.height;
                  }
                }
                labelPainter.dispose();

                return Wrap(
                  key: const ValueKey('employer_dashboard_stats'),
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (index, metric) in metrics.indexed)
                      SizedBox(
                        width: width,
                        child: _StatCard(
                          value: metric.$1,
                          label: metric.$2,
                          icon: metric.$3,
                          accent: metric.$4,
                          isCountLoading: metric.$5,
                          labelStyle: labelStyle,
                          labelHeight: labelHeight,
                          onTap: () => _openJobsSubTab(index),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  static const padding = 14.0;

  final int value;
  final String label;
  final IconData icon;
  final Color accent;
  final bool isCountLoading;
  final TextStyle labelStyle;
  final double labelHeight;
  final VoidCallback onTap;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.accent,
    required this.isCountLoading,
    required this.labelStyle,
    required this.labelHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final valueHeight = MediaQuery.textScalerOf(context).scale(26) * 1.16;
    return Material(
      color: AppColors.cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: 0.20)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 26, color: accent),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: accent,
                  ),
                ],
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: valueHeight,
                child: isCountLoading
                    ? Center(
                        widthFactor: 1,
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                          ),
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          '$value',
                          style: const TextStyle(
                            fontSize: 26,
                            height: 1.12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimaryLight,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: labelHeight),
                child: Text(label, style: labelStyle),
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
    if (Get.isRegistered<JobsController>()) JobsController.to.openJobsSubTab(subTab);
    if (Get.isRegistered<MainController>()) MainController.to.changeTab(1);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        children: [
          _DashboardSectionTitle(
            TKeys.myJobs.tr,
            action: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _openAllJobs,
                child: Text(TKeys.seeMore.tr, textAlign: TextAlign.end),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Obx(() {
            final tab = controller.homeJobsTab.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                border: Border.all(color: AppColors.borderLight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: _HomeJobsTabChip(
                        label: TKeys.activeJobs.tr,
                        icon: Icons.toggle_on_rounded,
                        selected: tab == 'active',
                        onTap: () => controller.setHomeJobsTab('active'),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _HomeJobsTabChip(
                        key: const ValueKey('employer_home_jobs_inactive'),
                        label: TKeys.inactiveJobs.tr,
                        icon: Icons.toggle_off_outlined,
                        selected: tab == 'inactive',
                        onTap: () => controller.setHomeJobsTab('inactive'),
                      ),
                    ),
                  ],
                ),
              ),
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
  final VoidCallback onTap;

  const _HomeJobsTabChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.textSecondaryLight;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.secondary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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

      // Keep the preview in one sliver when job status changes move rows.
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
        (categoryTag ?? categoryParent ?? '').isNotEmpty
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
        : (isActive ? AppColors.success : AppColors.textSecondaryLight);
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

    final meta = [
      if (salary.isNotEmpty) (Icons.currency_rupee_rounded, salary),
      if (location.isNotEmpty) (Icons.location_on_outlined, location),
      if (displayDate != null && displayDate.isNotEmpty)
        (Icons.calendar_today_outlined, displayDate),
    ];
    final statusLabel = isActive ? TKeys.jobActive.tr : TKeys.jobInactive.tr;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: AppColors.borderLight),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardStatusRow(
            sizeStatusToContent: true,
            content: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelLarge.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            status: DecoratedBox(
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  statusText,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _CompanyLogo(logo: companyLogo, name: companyName),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (companyName.isNotEmpty)
                      Text(
                        companyName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (categoryLabel != null)
                      Text(
                        categoryLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 12,
              runSpacing: 5,
              children: [
                for (final (icon, label) in meta)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: AppColors.textSecondaryLight),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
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
          const Divider(height: 16, color: AppColors.borderLight),
          Row(
            children: [
              _ActionIconBox(
                label: TKeys.editJob.tr,
                icon: Icons.edit_outlined,
                color: AppColors.primaryDark,
                onTap: onEdit,
              ),
              const SizedBox(width: 6),
              _ActionIconBox(
                label: TKeys.duplicateJob.tr,
                icon: Icons.copy_outlined,
                color: AppColors.secondary,
                onTap: onDuplicate,
              ),
              if (canToggle) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusLabel,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Tooltip(
                  message: TKeys.jobToggleHint.tr,
                  child: Switch(
                    value: isActive,
                    activeTrackColor: AppColors.success,
                    onChanged: (_) => onToggle(),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionIconBox extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionIconBox({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      style: IconButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.09),
        foregroundColor: color,
        minimumSize: const Size.square(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 19),
      onPressed: onTap,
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
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Material(
        color: AppColors.secondary.withValues(alpha: 0.07),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.16)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(AppRoutes.subscription),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.premiumGoldBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_outlined,
                    color: AppColors.premiumGold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TKeys.promoTitle.tr,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        TKeys.promoSubtitle.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: AppColors.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardSectionTitle extends StatelessWidget {
  final String title;
  final Widget? action;

  const _DashboardSectionTitle(this.title, {this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.heading4.copyWith(
                color: AppColors.textPrimaryLight,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 8),
          Flexible(child: action!),
        ],
      ],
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
        icon: Icons.person_search_outlined,
        label: TKeys.jobRequests.tr,
        color: AppColors.secondary,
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
        color: AppColors.primaryDark,
        onTap: () => Get.toNamed(AppRoutes.notifications),
      ),
      _QuickItem(
        icon: Icons.bookmark_border_rounded,
        label: TKeys.savedCandidates.tr,
        color: AppColors.secondary,
        onTap: () => Get.toNamed(AppRoutes.savedCandidates),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(
        children: [
          _DashboardSectionTitle(TKeys.quickAccess.tr),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 4 : 2;
              const gap = 10.0;
              final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final item in items)
                    SizedBox(width: width, child: _QuickActionCard(item: item)),
                ],
              );
            },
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
  const _QuickItem({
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
    return Material(
      color: AppColors.cardLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, size: 18, color: item.color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w600,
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

      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 4.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DashboardSectionTitle(
              TKeys.jobRequests.tr,
              action: ctrl.requests.isEmpty
                  ? null
                  : Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: _openJobsRequestsTab,
                        child: Text(TKeys.seeMore.tr, textAlign: TextAlign.end),
                      ),
                    ),
            ),
            Text(
              TKeys.jobRequestsSubtitle.tr,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondaryLight),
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
                    child: JobRequestCardWidget(request: item, compact: true),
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
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DashboardSectionTitle(
              TKeys.aboutUs.tr,
              action: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Get.toNamed(AppRoutes.about),
                  child: Text(TKeys.readMore.tr, textAlign: TextAlign.end),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.aboutPeach,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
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
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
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
  final DashboardController controller;

  const _DrawerMore({required this.controller});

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
    void open(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    return Drawer(
      width: (MediaQuery.sizeOf(context).width - 48).clamp(0.0, 344.0),
      backgroundColor: AppColors.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppLogoSmall(width: 108, height: 46, centered: false),
                  const Spacer(),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    _DrawerProfile(controller: controller,
                        onTap: () => open(_HeroCard.openProfile)),
                    _DrawerSectionLabel(TKeys.dashboard.tr),
                    _DrawerItem(
                      label: TKeys.home.tr,
                      icon: Icons.home_outlined,
                      selected: true,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    _DrawerItem(
                      label: TKeys.myJobs.tr,
                      icon: Icons.work_outline_rounded,
                      onTap: () => open(() => MainController.to.changeTab(1)),
                    ),
                    _DrawerItem(
                      label: TKeys.savedCandidates.tr,
                      icon: Icons.bookmark_border_rounded,
                      onTap: () => open(() => Get.toNamed(AppRoutes.savedCandidates)),
                    ),
                    _DrawerItem(
                      label: TKeys.subscriptionPlans.tr,
                      icon: Icons.workspace_premium_outlined,
                      onTap: () => open(() => Get.toNamed(AppRoutes.subscription)),
                    ),
                    _DrawerSectionLabel(TKeys.more.tr),
                    _DrawerItem(
                      label: TKeys.aboutUs.tr,
                      icon: Icons.info_outline_rounded,
                      onTap: () => open(() => Get.toNamed(AppRoutes.about)),
                    ),
                    _DrawerItem(
                      label: TKeys.privacyPolicy.tr,
                      icon: Icons.shield_outlined,
                      onTap: () => open(() => SettingsController.to.openPage('privacy_policy')),
                    ),
                    _DrawerItem(
                      label: TKeys.termsConditions.tr,
                      icon: Icons.description_outlined,
                      onTap: () => open(() => SettingsController.to.openPage('terms_and_conditions')),
                    ),
                  ],
                ),
              ),
              const Divider(height: 14, color: AppColors.borderLight),
              TextButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: Text(TKeys.logout.tr),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  backgroundColor: AppColors.errorLight,
                  minimumSize: const Size.fromHeight(48),
                  alignment: AlignmentDirectional.centerStart,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerProfile extends StatelessWidget {
  final DashboardController controller;
  final VoidCallback onTap;

  const _DrawerProfile({required this.controller, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final name = controller.displayName;
      return Material(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _Avatar(logo: controller.companyLogo, name: name),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        TKeys.viewProfile.tr,
                        style: AppTextStyles.bodySmall.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  final String label;
  const _DrawerSectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 5),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryLight,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.label,
    required this.icon,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.secondary : AppColors.iconLight;
    return ListTile(
      selected: selected,
      selectedTileColor: AppColors.secondary.withValues(alpha: 0.09),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      minLeadingWidth: 22,
      horizontalTitleGap: 10,
      minTileHeight: 46,
      leading: Icon(icon, color: color, size: 21),
      title: Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(
          color: color,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: onTap,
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
