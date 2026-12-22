import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../shared/job_activity_notice.dart';
import '../../../shared/job_activity_popup.dart';
import '../../routes/app_routes.dart';
import '../dashboard/dashboard_controller.dart';
import 'main_controller.dart';
import '../dashboard/dashboard_screen.dart';
import '../jobs/screens/jobs_list_screen.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../widgets/common_dialog.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  DateTime? _lastBackPressed;
  final _visitedTabs = <int>{0};
  final _pageCache = <int, Widget>{};

  Widget _pageAt(int index) {
    return _pageCache.putIfAbsent(
      index,
      () => index == 0
          ? const DashboardScreen()
          : const JobsListScreen(),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (Get.isRegistered<MainController>()) {
        final controller = Get.find<MainController>();
        controller.refreshActiveTab(force: true);
        controller.refreshNotifications();
      }
    }
  }

  Future<void> _handleBackPress() async {
    final now = DateTime.now();
    final isSecondPress = _lastBackPressed != null &&
        now.difference(_lastBackPressed!) < const Duration(seconds: 2);

    if (isSecondPress) {
      _lastBackPressed = null;
      final shouldExit = await AppCommonDialog.show(
        title: TKeys.exitApp.tr,
        message: TKeys.exitAppMessage.tr,
        confirmLabel: TKeys.yes.tr,
        cancelLabel: TKeys.no.tr,
      );
      if (shouldExit == true) {
        SystemNavigator.pop();
      }
      return;
    }

    _lastBackPressed = now;
    Get.snackbar(
      '',
      TKeys.pressBackToExit.tr,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
      margin: EdgeInsets.all(12.w),
      borderRadius: 10.r,
      isDismissible: false,
      titleText: const SizedBox.shrink(),
      messageText: Text(
        TKeys.pressBackToExit.tr,
        style: TextStyle(color: Colors.white, fontSize: 14.sp),
      ),
      backgroundColor: Colors.black87,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MainController>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        AppNavigator.handleMainShellBack(
          selectedTab: controller.selectedIndex,
          goTab: controller.changeTab,
          onExitRequest: _handleBackPress,
        );
      },
      child: Obx(
        () {
          final selected = controller.selectedIndex;
          _visitedTabs.add(selected);
          return Scaffold(
            body: Obx(() {
              final dashboard = Get.find<DashboardController>();
              final activity = dashboard.nextIncomingApplication;
              final reply = controller.nextCandidateReply;
              return JobActivityPopup(
                notice: reply != null
                    ? JobActivityNotice.replied
                    : activity == null
                    ? null
                    : JobActivityNotice.applied,
                jobTitle: reply?.jobTitle ?? activity?.jobTitle ?? '',
                onShown: () => reply != null
                    ? controller.acknowledgeCandidateReply(reply)
                    : activity != null &&
                        dashboard.acknowledgeIncomingApplication(activity),
                onOpen: () {
                  if (reply != null) {
                    if (reply.jobId.isNotEmpty && reply.applicationId.isNotEmpty) {
                      Get.toNamed(
                        AppRoutes.applicationDetail,
                        arguments: {
                          'jobId': reply.jobId,
                          'applicationId': reply.applicationId,
                        },
                      );
                    } else {
                      Get.toNamed(AppRoutes.notifications);
                    }
                    return;
                  }
                  if (activity == null) return;
                  Get.toNamed(
                    AppRoutes.jobDetail,
                    arguments: {
                      'jobId': activity.jobId,
                      'candidateTab': activity.stage.name,
                    },
                  );
                },
                child: IndexedStack(
                  index: selected,
                  children: List.generate(2, (tab) {
                    if (!_visitedTabs.contains(tab)) {
                      return const SizedBox.shrink();
                    }
                    return _pageAt(tab);
                  }),
                ),
              );
            }),
            bottomNavigationBar: _BottomNav(controller: controller),
          );
        },
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final MainController controller;
  const _BottomNav({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppSizes.bottomNavHeight,
          child: Obx(() {
            final selected = controller.selectedIndex;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: TKeys.home.tr,
                    selected: selected == 0,
                    onTap: () => controller.changeTab(0),
                  ),
                ),
                _CreateJobButton(controller: controller),
                Expanded(
                  child: _NavItem(
                    icon: Icons.work_outline_rounded,
                    activeIcon: Icons.work_rounded,
                    label: TKeys.myJobs.tr,
                    selected: selected == 1,
                    onTap: () => controller.changeTab(1),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondaryLight;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: AppSizes.bottomNavHeight,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                selected ? activeIcon : icon,
                key: ValueKey(selected),
                size: AppSizes.navIconSize,
                color: color,
              ),
            ),
            SizedBox(height: 2.r),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: color,
                fontSize: 11.sp,
                height: 1.1,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateJobButton extends StatelessWidget {
  final MainController controller;
  const _CreateJobButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.bottomNavHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => controller.openCreateJobSheet(context),
            child: Container(
              width: AppSizes.createJobButton,
              height: AppSizes.createJobButton,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.ctaGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.38),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 26.r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
