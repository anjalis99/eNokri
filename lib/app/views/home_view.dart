import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../shared/job_activity_notice.dart';
import '../../shared/job_activity_popup.dart';
import '../controllers/home_controller.dart';
import '../controllers/localization_controller.dart';
import '../controllers/my_job_requests_controller.dart';
import '../controllers/my_jobs_controller.dart';
import '../routes/app_pages.dart';
import '../themes/app_colors.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/job_request_card.dart';
import 'account/account_view.dart';
import 'home/home_tab.dart';
import 'my_jobs/my_jobs_tab.dart';
import 'search/search_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  DateTime? _lastBackPressed;
  final _visitedTabs = <int>{0};
  final _tabCache = <int, Widget>{};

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
    if (state == AppLifecycleState.resumed &&
        Get.isRegistered<HomeController>()) {
      final home = Get.find<HomeController>();
      home.refreshJobsBadgeNow();
      home.refreshNotificationCount();
      home.refreshApplicationActivity(afterCurrent: true);
      if (Get.isRegistered<MyJobRequestsController>()) {
        Get.find<MyJobRequestsController>().fetchRequests(silent: true);
      }
      home.fetchCategories(forceRefresh: true);
      home.fetchBanners();
      home.onAppResumedPremium();
    }
  }

  Widget _tabAt(int tab, int activeIndex) {
    final child = _tabCache.putIfAbsent(tab, () {
      switch (tab) {
        case 0:
          return HomeTab();
        case 1:
          return const SearchView(embedded: true);
        case 2:
          return const _JobRequestTab();
        case 3:
          return const MyJobsTab();
        case 4:
          return const AccountView(embedded: true);
        default:
          return const SizedBox.shrink();
      }
    });
    return ExcludeFocus(excluding: activeIndex != tab, child: child);
  }

  Future<bool> _onWillPop() async {
    final controller = Get.find<HomeController>();
    if (controller.tabIndex.value != 0) {
      controller.changeTab(0);
      return false;
    }

    final now = DateTime.now();
    final isDoublePress = _lastBackPressed != null &&
        now.difference(_lastBackPressed!) < const Duration(seconds: 2);

    if (isDoublePress) {
      final shouldExit = await Get.dialog<bool>(
        AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'exit_app'.tr,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text('exit_app_msg'.tr),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('no'.tr),
            ),
            ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text('yes'.tr),
            ),
          ],
        ),
      );
      if (shouldExit == true) {
        SystemNavigator.pop();
      }
      return false;
    }

    _lastBackPressed = now;
    Get.snackbar(
      '',
      'press_back_to_exit'.tr,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(12),
      borderRadius: 10,
      isDismissible: false,
      titleText: const SizedBox.shrink(),
      messageText: Text(
        'press_back_to_exit'.tr,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      backgroundColor: Colors.black87,
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onWillPop();
      },
      child: SafeArea(
        top: false,
        bottom: false,
        child: Scaffold(
          extendBody: true,
          body: Obx(
            () {
              final i = controller.tabIndex.value;
              _visitedTabs.add(i);
              final jobs = Get.find<MyJobsController>();
              final application = jobs.nextOutcomePopup;
              final requests = Get.find<MyJobRequestsController>();
              final request = requests.nextOutcomePopup;
              final jobTitle = application?.jobTitle ?? '';
              return JobActivityPopup(
                notice: JobActivityNotice.fromStatus(
                  application?.status ?? request?.status ?? '',
                ),
                jobTitle: jobTitle.isNotEmpty
                    ? jobTitle
                    : application?.job.title ?? request?.categoryName ?? '',
                onShown: () {
                  if (application != null) {
                    return jobs.markOutcomePopupShown(application);
                  }
                  return request != null && requests.markOutcomePopupShown(request);
                },
                onOpen: () {
                  if (application != null) {
                    Get.toNamed(Routes.myJobDetail, arguments: application);
                  } else if (request != null) {
                    Get.toNamed(Routes.jobRequestDetail, arguments: request);
                  }
                },
                child: IndexedStack(
                  index: i,
                  children: List.generate(5, (tab) {
                    if (!_visitedTabs.contains(tab)) {
                      return const SizedBox.shrink();
                    }
                    return _tabAt(tab, i);
                  }),
                ),
              );
            },
          ),
          bottomNavigationBar: Obx(
            () => Material(
              type: MaterialType.transparency,
              child: CurvedBottomNavBar(
                currentIndex: controller.tabIndex.value,
                onTap: controller.changeTab,
                badgeCounts: const [0, 0, 0, 0, 0],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JobRequestTab extends StatelessWidget {
  const _JobRequestTab();

  @override
  Widget build(BuildContext context) {
    final bottomInset = CurvedBottomNavBar.contentBottomInset(context);
    final controller = Get.find<MyJobRequestsController>();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Obx(() {
              if (Get.isRegistered<LocalizationController>()) {
                Get.find<LocalizationController>().currentLanguage.value;
              }
              return Column(
                children: [
                  Text(
                    'job_request_header_title'.tr,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'job_request_tab_intro'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textGray,
                      height: 1.45,
                    ),
                  ),
                ],
              );
            }),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.requests.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              // No requests yet — show empty state (not "No data found").
              if (controller.requests.isEmpty) {
                return const _NearbyEmptyState();
              }

              return RefreshIndicator(
                onRefresh: controller.fetchRequests,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(0, 0, 0, bottomInset + 24),
                  itemCount: controller.requests.length,
                  itemBuilder: (_, index) {
                    final request = controller.requests[index];
                    return JobRequestCard(
                      request: request,
                      statusLabel: controller.statusLabelFor(request.status),
                      onTap: () async {
                        final refreshed = await Get.toNamed(
                          Routes.jobRequestDetail,
                          arguments: request,
                        );
                        if (refreshed == true) {
                          controller.fetchRequests();
                        }
                      },
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _NearbyEmptyState extends StatelessWidget {
  const _NearbyEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 72,
              color: AppColors.textGray.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'no_job_requests_yet'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'job_requests_appear_here'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
