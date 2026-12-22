import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/session/account_type.dart';
import '../../../core/session/session_manager.dart';
import '../../core/base_controller.dart';
import '../../models/job_model.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../repositories/job_repository.dart';
import '../dashboard/dashboard_controller.dart';
import '../jobs/jobs_controller.dart';
import '../notifications/notifications_controller.dart';

class MainController extends BaseController {
  static MainController get to => Get.find();

  /// 0 = Home/Dashboard, 1 = My Jobs
  final _selectedIndex = 0.obs;
  DateTime? _homeRefreshedAt;
  Timer? _homeActivityTimer;
  final _replies = <({String session, String jobId, String applicationId, String jobTitle})>[].obs;
  int get selectedIndex => _selectedIndex.value;
  RxInt get selectedIndexRx => _selectedIndex;

  @override
  void onInit() {
    super.onInit();
    // Warm create-job category cache so form dropdown opens quickly.
    JobRepository.prefetchCategories();
    _homeActivityTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
      if (Get.currentRoute == AppRoutes.main) refreshHomeJobActivity();
      refreshNotifications();
    });
  }

  @override
  void onClose() {
    _homeActivityTimer?.cancel();
    super.onClose();
  }

  void changeTab(int index) {
    _selectedIndex.value = index;
    if (index == 0) {
      refreshHomeTab();
    } else if (index == 1) {
      refreshMyJobsTab();
    }
  }

  String get selectedJobsStatus => Get.isRegistered<JobsController>()
      ? JobsController.to.selectedStatus ?? 'active'
      : 'active';

  void showSavedJob({
    required String status,
    JobModel? createdJob,
    String? savedJobId,
  }) {
    JobsController.to.showSavedJob(
      status: status,
      createdJob: createdJob,
      savedJobId: savedJobId,
    );
    _selectedIndex.value = 1;
    if (Get.isRegistered<DashboardController>()) {
      unawaited(Get.find<DashboardController>().loadDashboard(showLoading: false));
    }
  }

  void refreshHomeTab({bool showLoading = false, bool force = false}) {
    if (!AppPreferences.isLoggedIn()) return;
    if (!Get.isRegistered<DashboardController>()) return;
    final dashboard = Get.find<DashboardController>();
    final recentlyLoaded = _homeRefreshedAt != null &&
        DateTime.now().difference(_homeRefreshedAt!) <
            const Duration(seconds: 25);
    // Re-tapping Home used to refetch banners, jobs, counts and About Us.
    // Those height changes snapped the scrolled page back and felt like kampan.
    if (!force && !showLoading && dashboard.hasHomeContent && recentlyLoaded) {
      refreshHomeJobActivity();
      return;
    }
    _homeRefreshedAt = DateTime.now();
    dashboard.loadDashboard(showLoading: showLoading);
  }

  ({String session, String jobId, String applicationId, String jobTitle})?
      get nextCandidateReply {
    final session = SessionManager.notificationSessionKey(AccountType.employer);
    return _replies.firstWhereOrNull((reply) => reply.session == session);
  }

  void queueCandidateReply({
    required String jobId,
    required String applicationId,
    required String jobTitle,
  }) {
    final session = SessionManager.notificationSessionKey(AccountType.employer);
    if (isClosed || session == null) return;
    _replies.add((
      session: session,
      jobId: jobId,
      applicationId: applicationId,
      jobTitle: jobTitle,
    ));
  }

  bool acknowledgeCandidateReply(
    ({String session, String jobId, String applicationId, String jobTitle}) reply,
  ) => reply == nextCandidateReply && _replies.remove(reply);

  void refreshHomeJobActivity({String? notifiedJobId}) {
    if (isClosed ||
        !AppPreferences.isLoggedIn() ||
        !Get.isRegistered<DashboardController>()) {
      return;
    }

    unawaited(
      Get.find<DashboardController>().refreshHomeJobActivity(
        notifiedJobId: notifiedJobId,
      ),
    );
  }

  void refreshNotifications() {
    if (!AppPreferences.isLoggedIn() || !Get.isRegistered<NotificationsController>()) {
      return;
    }
    final inbox = Get.find<NotificationsController>();
    unawaited(Get.currentRoute == AppRoutes.notifications
        ? inbox.loadNotifications()
        : inbox.refreshUnreadCount());
  }

  void refreshMyJobsTab({bool showLoading = false}) {
    if (!AppPreferences.isLoggedIn()) return;
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().loadJobs(
        refresh: true,
        showLoading: showLoading,
      );
    }
  }

  void refreshActiveTab({bool showLoading = false, bool force = false}) {
    if (selectedIndex == 0) {
      refreshHomeTab(showLoading: showLoading, force: force);
    } else if (selectedIndex == 1) {
      refreshMyJobsTab(showLoading: showLoading);
    }
  }

  void openCreateJobSheet(BuildContext context) {
    Get.toNamed(AppRoutes.createJob);
  }
}
