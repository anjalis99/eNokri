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
      () => index == 0 ? const DashboardScreen() : const JobsListScreen(),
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
    final isSecondPress =
        _lastBackPressed != null &&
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
      child: Obx(() {
        final selected = controller.selectedIndex;
        _visitedTabs.add(selected);
        return Scaffold(
          backgroundColor: selected == 0
              ? AppColors.employerHomeBackground
              : null,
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
                  if (reply.jobId.isNotEmpty &&
                      reply.applicationId.isNotEmpty) {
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
          bottomNavigationBar: _BottomNav(
            controller: controller,
            selectedIndex: selected,
          ),
        );
      }),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final MainController controller;
  final int selectedIndex;

  const _BottomNav({required this.controller, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Material(
            color: AppColors.cardLight,
            elevation: 10,
            shadowColor: AppColors.backgroundDark.withValues(alpha: 0.22),
            surfaceTintColor: Colors.transparent,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              maintainBottomViewPadding: true,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.homeContentWidth,
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _NavItem(
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: TKeys.home.tr,
                            selected: selectedIndex == 0,
                            onTap: () => controller.changeTab(0),
                          ),
                        ),
                        const Spacer(),
                        Expanded(
                          child: _NavItem(
                            icon: Icons.work_outline_rounded,
                            activeIcon: Icons.work_rounded,
                            label: TKeys.myJobs.tr,
                            selected: selectedIndex == 1,
                            onTap: () => controller.changeTab(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            child: Material(
              shape: const CircleBorder(),
              color: Colors.white,
              elevation: 3,
              shadowColor: AppColors.backgroundDark.withValues(alpha: 0.18),
              child: IconButton.filled(
                tooltip: TKeys.postNewJobTitle.tr,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.employerHomeAction,
                  foregroundColor: Colors.white,
                  fixedSize: const Size.square(45),
                  side: const BorderSide(color: Colors.white, width: 3),
                ),
                onPressed: () => controller.openCreateJobSheet(context),
                icon: const Icon(Icons.add_rounded, size: 23),
              ),
            ),
          ),
        ),
      ],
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
    final color = selected ? AppColors.employerHomeAction : AppColors.iconLight;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, size: 24, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.navigationLabel.copyWith(
                  color: color,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
