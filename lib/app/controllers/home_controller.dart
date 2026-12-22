import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../data/api_config.dart';
import '../data/job_model.dart';
import '../data/jobs_badge_model.dart';
import '../data/jobs_query_params.dart';
import '../data/jobs_response_parser.dart';
import '../data/api_service.dart';
import '../data/app_features_model.dart';
import '../data/banner_model.dart';
import '../data/job_category_model.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/job_categories_loader.dart';
import '../services/profile_completion_flow.dart';
import '../services/profile_completion_service.dart';
import '../services/profile_gate.dart';
import '../services/new_job_notification_service.dart';
import '../utils/app_utils.dart';
import '../services/jobs_badge_logic.dart';
import '../services/unseen_jobs_store.dart';
import 'my_job_requests_controller.dart';
import 'my_jobs_controller.dart';
import 'notification_controller.dart';
import 'search_jobs_controller.dart';
import 'category_jobs_controller.dart';
import 'account_controller.dart';
import 'premium_controller.dart';

typedef _UnreadJobCategory = ({int? categoryId, String? slug});

typedef _JobsBadgeScope = ({
  String userId,
  String token,
  int cityId,
  String userType,
});

class HomeController extends GetxController {
  HomeController({ApiService? categoriesApi, ApiService? badgeApi})
      : _categoriesApi = categoriesApi,
        _badgeApi = badgeApi ?? ApiService();

  final ApiService _badgeApi;

  final ApiService? _categoriesApi;
  final RxInt tabIndex = 0.obs;
  final userName = ''.obs;
  final profilePhoto = ''.obs;

  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final RxBool isBannerLoading = true.obs;
  final RxInt currentBannerIndex = 0.obs;

  final RxList<JobCategory> allCategories = <JobCategory>[].obs;
  final RxBool isCategoriesLoading = true.obs;
  final RxBool hasCategoriesError = false.obs;
  ({int cityId, String userType})? _categoriesScope;
  Future<void>? _categoriesRequest;
  DateTime? _lastCategoriesCheck;
  static const _categoriesRefreshInterval = Duration(minutes: 1);
  Set<int> _recentCategoryIds = {};

  bool get hasCategoryCity => (_categoriesScope?.cityId ?? 0) > 0;

  ({int cityId, String userType}) get _selectedCategoriesScope {
    final storage = UserStorage();
    return (cityId: storage.cityId, userType: storage.userType);
  }

  final Rxn<AppAboutSection> aboutSection = Rxn<AppAboutSection>();
  final RxBool isAboutLoading = true.obs;

  /// Live profile completion % for educated users (0–100).
  final RxInt profileCompletionPercent = 0.obs;
  final RxBool isProfileComplete = true.obs;
  final RxBool isProfileCompletionLoading = true.obs;
  final RxBool profileCardDismissed = false.obs;
  final RxnString profileFirstMissingRoute = RxnString();

  final _jobsBadge = (ids: <int>{}, byCategory: <int, int>{}).obs;
  Map<int, _UnreadJobCategory> _unreadJobs = {};
  final Set<int> _seenJobIds = {};
  static const _seenJobIdsKey = 'viewed_new_job_ids_by_user';
  _JobsBadgeScope? _badgeScope;
  Future<void>? _badgeRequest;
  Timer? _badgePollTimer;
  Timer? _applicationActivityTimer;

  /// NEW_JOB_POSTED push/in-app alerts only — not account active/inactive.
  final RxBool newJobNotificationsEnabled = true.obs;
  final RxBool isNewJobNotificationUpdating = false.obs;

  bool get showProfileCompletionCard =>
      !isProfileCompletionLoading.value &&
      !isProfileComplete.value &&
      !profileCardDismissed.value;

  int get displayNewJobsCount => _jobsBadge.value.ids.length;

  int newJobsCountForCategory(int categoryId) =>
      _jobsBadge.value.byCategory[categoryId] ?? 0;

  @override
  void onInit() {
    super.onInit();
    refreshFromStorage();
    _initNewJobNotificationSetting();
    fetchBanners();
    fetchAboutSection();
    fetchProfileCompletion();
    fetchHomeJobsBadge();
    refreshNotificationCount();
    unawaited(refreshApplicationActivity());
    _startBadgeAutoRefresh();
    _startApplicationActivityRefresh();
    _initPremium();
  }

  PremiumController? get _premium {
    try {
      return Get.find<PremiumController>();
    } catch (_) {
      return null;
    }
  }

  void _initPremium() {
    final premium = _premium;
    if (premium == null) return;
    premium.syncFromStorage();
    premium.retryPendingPurchase();
    premium.loadExpiryAlert();
  }

  /// App resume: replay an unconfirmed payment and refresh the banner.
  void onAppResumedPremium() {
    final premium = _premium;
    if (premium == null) return;
    premium.retryPendingPurchase();
    premium.loadExpiryAlert();
  }

  _JobsBadgeScope? get _currentBadgeScope {
    final user = UserStorage();
    if (!user.isLoggedIn) return null;
    return (
      userId: user.userId,
      token: user.token,
      cityId: user.cityId,
      userType: user.userType,
    );
  }

  void _syncBadgeScope() {
    final scope = _currentBadgeScope;
    if (scope == _badgeScope) return;
    _badgeScope = scope;
    _badgeRequest = null;
    _unreadJobs = {};
    _seenJobIds.clear();
    if (scope != null && scope.userId.isNotEmpty) {
      final raw = GetStorage().read('$_seenJobIdsKey:${scope.userId}');
      if (raw is List) _seenJobIds.addAll(raw.whereType<int>());
      final cachedJobs = GetStorage().read(_badgeCacheKey(scope));
      if (cachedJobs is List) {
        for (final item in cachedJobs.whereType<Map>()) {
          final id = item['id'];
          if (id is! int || id <= 0 || _seenJobIds.contains(id)) continue;
          _unreadJobs[id] = (
            categoryId: JobsResponseParser.asInt(item['category_id']),
            slug: item['slug']?.toString(),
          );
        }
      }
    }
    _publishJobsBadge();
  }

  String _badgeCacheKey(_JobsBadgeScope scope) =>
      'jobs_badge_snapshot:${scope.userId}:${scope.cityId}:${scope.userType}';

  Future<void> refreshApplicationActivity({bool afterCurrent = false}) async {
    if (isClosed ||
        !UserStorage().isLoggedIn ||
        !Get.isRegistered<MyJobsController>()) {
      return;
    }
    await Get.find<MyJobsController>().fetchApplications(
      silent: true,
      afterCurrent: afterCurrent,
    );
  }

  void _startBadgeAutoRefresh() {
    _badgePollTimer?.cancel();
    _badgePollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (isClosed || !UserStorage().isLoggedIn ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      // Auto-sync badges while app is open (new job posted by employer).
      unawaited(refreshJobsBadgeNow());
      final lastCategoriesCheck = _lastCategoriesCheck;
      if (tabIndex.value == 0 &&
          (lastCategoriesCheck == null ||
              DateTime.now().difference(lastCategoriesCheck) >=
                  _categoriesRefreshInterval)) {
        unawaited(fetchCategories(forceRefresh: true));
      }
      unawaited(refreshNotificationCount());
    });
  }

  void _startApplicationActivityRefresh() {
    _applicationActivityTimer?.cancel();
    _applicationActivityTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final route = Get.currentRoute;
      if (route == Routes.home || route == Routes.myJobDetail) {
        unawaited(refreshApplicationActivity());
      }
      if ((route == Routes.home || route == Routes.jobRequestDetail) &&
          Get.isRegistered<MyJobRequestsController>()) {
        final requests = Get.find<MyJobRequestsController>();
        if (requests.requests.any(
          (request) => const {'active', 'pending', 'open', 'shortlisted'}
              .contains(request.status),
        )) {
          unawaited(requests.fetchRequests(silent: true));
        }
      }
    });
  }

  void _initNewJobNotificationSetting() {
    newJobNotificationsEnabled.value =
        UserStorage().newJobNotificationsEnabled;
  }

  void _applyNewJobNotificationFromHome(dynamic response) {
    final enabled =
        NewJobNotificationService.parseEnabledFromHomeResponse(response);
    if (enabled == null) return;
    newJobNotificationsEnabled.value = enabled;
    UserStorage().updateNewJobNotificationsEnabled(enabled);
  }

  Future<void> toggleNewJobNotifications(bool value) async {
    if (isNewJobNotificationUpdating.value || !UserStorage().isLoggedIn) {
      return;
    }

    final previous = newJobNotificationsEnabled.value;
    newJobNotificationsEnabled.value = value;
    isNewJobNotificationUpdating.value = true;

    try {
      final updated =
          await NewJobNotificationService.updateNewJobNotificationSetting(
        value,
      );
      newJobNotificationsEnabled.value = updated;
      AppUtils.showSuccess(
        updated
            ? 'new_job_notifications_on'.tr
            : 'new_job_notifications_off'.tr,
      );
    } catch (e) {
      newJobNotificationsEnabled.value = previous;
      final err = e.toString();
      if (err.contains('Unauthorized')) return;
      if (err.contains('No internet')) {
        AppUtils.showError('no_internet'.tr);
      } else {
        AppUtils.showError(
          err == 'something_went_wrong' || err == 'invalid_server_response'
              ? 'new_job_notifications_update_failed'.tr
              : err,
        );
      }
    } finally {
      isNewJobNotificationUpdating.value = false;
    }
  }

  Future<void> refreshNotificationCount() async {
    if (!UserStorage().isLoggedIn) return;
    try {
      final inbox = Get.find<NotificationController>();
      if (Get.currentRoute == Routes.notifications) {
        await inbox.fetchNotifications();
      } else {
        await inbox.fetchUnreadCount();
      }
    } catch (_) {}
  }

  void _publishJobsBadge() {
    final counts = <int, int>{};
    for (final job in _unreadJobs.values) {
      final categoryId = job.categoryId;
      if (categoryId == null) continue;
      final homeId = JobsBadgeLogic.resolveHomeCategoryId(
        categoryId: categoryId,
        slug: job.slug,
        homeCategories: allCategories,
      );
      counts.update(homeId, (count) => count + 1, ifAbsent: () => 1);
    }
    final ids = _unreadJobs.keys.toSet();
    final current = _jobsBadge.value;
    if (setEquals(current.ids, ids) && mapEquals(current.byCategory, counts)) {
      return;
    }
    _jobsBadge.value = (ids: ids, byCategory: counts);
  }

  /// Viewing a detail is the read event for both category and All Jobs routes.
  void markJobViewed(int jobId) {
    if (jobId <= 0 || isClosed) return;
    _syncBadgeScope();
    final scope = _badgeScope;
    if (scope == null || !_seenJobIds.add(jobId)) return;

    if (scope.userId.isNotEmpty) {
      unawaited(
        _saveBadgeData('$_seenJobIdsKey:${scope.userId}', _seenJobIds.toList()),
      );
    }
    if (_unreadJobs.remove(jobId) != null) _publishJobsBadge();
  }

  Future<void> _saveBadgeData(String key, Object value) async {
    try {
      await GetStorage().write(key, value);
    } catch (_) {
      debugPrint('[Home] Could not save job badge data');
    }
  }

  bool isJobUnseen(int jobId) => _jobsBadge.value.ids.contains(jobId);

  Future<void> refreshJobsBadgeNow() => _refreshJobsBadge(preferHome: false);

  Future<void> fetchHomeJobsBadge() => _refreshJobsBadge(preferHome: true);

  Future<void> _refreshJobsBadge({required bool preferHome}) async {
    if (isClosed) return;
    _syncBadgeScope();
    final scope = _badgeScope;
    if (scope == null) return;
    final pending = _badgeRequest;
    if (pending != null) return pending;

    late final Future<void> request;
    bool isCurrent() =>
        !isClosed &&
        scope == _currentBadgeScope &&
        identical(request, _badgeRequest);

    request = Future<void>.microtask(
      () => _loadJobsBadge(scope, preferHome: preferHome, isCurrent: isCurrent),
    ).whenComplete(() {
      if (identical(request, _badgeRequest)) _badgeRequest = null;
    });
    _badgeRequest = request;
    await request;
  }

  Future<void> _loadJobsBadge(
    _JobsBadgeScope scope, {
    required bool preferHome,
    required bool Function() isCurrent,
  }) async {
    try {
      if (!isCurrent()) return;
      var badge = await _readJobsBadge(fromHome: preferHome, isCurrent: isCurrent);
      if (!isCurrent()) return;
      badge ??= await _readJobsBadge(fromHome: !preferHome, isCurrent: isCurrent);
      if (!isCurrent() || badge == null) return;

      final jobs = await _fetchUnreadJobCandidates(badge, isCurrent);
      if (!isCurrent() || jobs == null) return;

      // A detail may have been opened while any of the requests was in flight.
      jobs.removeWhere((id, _) => _seenJobIds.contains(id));
      if (mapEquals(_unreadJobs, jobs)) return;
      _unreadJobs = jobs;
      _publishJobsBadge();
      if (scope.userId.isNotEmpty) {
        unawaited(_saveBadgeData(_badgeCacheKey(scope), [
          for (final entry in jobs.entries)
            {
              'id': entry.key,
              'category_id': entry.value.categoryId,
              'slug': entry.value.slug,
            },
        ]));
      }
    } catch (_) {
      // Keep the last complete snapshot on transport or paging failures.
    }
  }

  Future<JobsBadgeData?> _readJobsBadge({
    required bool fromHome,
    required bool Function() isCurrent,
  }) async {
    try {
      if (fromHome) {
        final response = await _badgeApi.getHome();
        if (!isCurrent()) return null;
        _applyNewJobNotificationFromHome(response);
        return JobsBadgeData.fromHomeResponse(response);
      }
      return JobsBadgeData.fromCountResponse(await _badgeApi.getNewJobsCount());
    } catch (_) {
      return null;
    }
  }

  Future<Map<int, _UnreadJobCategory>?> _fetchUnreadJobCandidates(
    JobsBadgeData badge,
    bool Function() isCurrent,
  ) async {
    final jobs = <int, _UnreadJobCategory>{};
    if (!badge.schemaReady || badge.newJobsCount == 0) return jobs;

    final since = badge.since ?? badge.lastJobsSeenAt;
    final perPage = (badge.newJobsCount + 30).clamp(30, 100);
    final fetchedIds = <int>{};
    for (var page = 1; ; page++) {
      final endpoint = JobsQueryParams(page: page, perPage: perPage)
          .toFiltersEndpoint();
      final response = await _badgeApi.getAuth(endpoint);
      if (!isCurrent() || !JobsResponseParser.isOk(response)) return null;
      final data = response is Map ? response['data'] : null;
      if (data is! Map ||
          !['items', 'jobs', 'results'].any((key) => data[key] is List)) {
        return null;
      }
      final items = JobsResponseParser.parseRawItems(response);
      var hasNewId = false;
      var hasOlderJob = false;
      for (final item in items) {
        final id = UnseenJobsStore.jobIdFromMap(item);
        if (id <= 0 || !fetchedIds.add(id)) continue;
        hasNewId = true;
        if (since != null) {
          final postedAt = UnseenJobsStore.postedAtFromMap(item);
          if (postedAt == null) continue;
          if (!JobsBadgeLogic.isJobNew(postedAt: postedAt, since: since)) {
            hasOlderJob = true;
            continue;
          }
        }
        if (JobApplicationAvailability.fromJobJson(item) ==
            JobApplicationAvailability.filled) {
          continue;
        }
        jobs[id] = (
          categoryId: JobsBadgeLogic.parentCategoryIdFromMap(item),
          slug: JobsBadgeLogic.categorySlugFromMap(item),
        );
        if (since == null && jobs.length == badge.newJobsCount) return jobs;
      }
      // The recent feed is newest-first. Finish after the watermark page.
      if (hasOlderJob ||
          !JobsResponseParser.hasMorePages(
            JobsResponseParser.parsePagination(response),
            page: page,
            receivedCount: items.length,
            perPage: perPage,
          )) {
        return jobs;
      }
      if (!hasNewId) return null;
    }
  }

  Future<void> fetchBanners() async {
    final hadBanners = banners.isNotEmpty;
    if (!hadBanners) isBannerLoading.value = true;
    try {
      // Banners are public. A stale login token must not turn this into a
      // 401/403 that logs the user out or hides the carousel.
      dynamic response;
      try {
        response = await ApiService()
            .get(ApiConfig.bannersEndpoint)
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        response = await ApiService()
            .get(ApiConfig.bannersEndpoint)
            .timeout(const Duration(seconds: 20));
      }
      if (response is Map && response['success'] == true) {
        final data = response['data'];
        final items = data is Map ? data['items'] : null;
        if (items is List) {
          banners.value = items
              .whereType<Map>()
              .map((e) {
                try {
                  return BannerModel.fromJson(Map<String, dynamic>.from(e));
                } catch (_) {
                  return null;
                }
              })
              .whereType<BannerModel>()
              .where((b) {
                final type = b.type.toLowerCase();
                return type.isEmpty || type == 'user';
              })
              .where((b) => (b.image ?? '').trim().isNotEmpty)
              .toList();
        }
      }
    } catch (_) {
      // Keep the last successful banners so a brief network blip does not
      // make the carousel disappear.
    } finally {
      isBannerLoading.value = false;
    }
  }

  Future<void> fetchCategories({bool forceRefresh = false}) async {
    final scope = _selectedCategoriesScope;
    final cityId = scope.cityId;
    final scopeChanged = scope != _categoriesScope;
    if (scopeChanged) {
      _categoriesScope = scope;
      _categoriesRequest = null;
      allCategories.clear();
      _recentCategoryIds.clear();
    }

    final pending = _categoriesRequest;
    if (pending != null) return pending;
    if (cityId <= 0) {
      hasCategoriesError.value = false;
      isCategoriesLoading.value = false;
      return;
    }
    if (!scopeChanged && !forceRefresh && !hasCategoriesError.value) return;

    _lastCategoriesCheck = DateTime.now();
    if (scopeChanged || (allCategories.isEmpty && hasCategoriesError.value)) {
      isCategoriesLoading.value = true;
    }
    hasCategoriesError.value = false;
    late final Future<void> request;
    bool isCurrent() => !isClosed && identical(_categoriesRequest, request);

    request = JobCategoriesLoader.loadForCity(cityId, apiService: _categoriesApi)
        .then<void>(
          (categories) {
            if (isCurrent()) applyCategories(categories);
          },
          onError: (Object error) {
            if (!isCurrent()) return;
            hasCategoriesError.value = true;
            debugPrint('[Home] categories load error: $error');
          },
        )
        .whenComplete(() {
          if (!isCurrent()) return;
          _categoriesRequest = null;
          isCategoriesLoading.value = false;
        });
    _categoriesRequest = request;
    await request;
  }

  void applyCategories(List<JobCategory> categories) {
    if (categories.length == allCategories.length &&
        categories.indexed.every(
          (entry) => _sameCategory(entry.$2, allCategories[entry.$1]),
        )) {
      return;
    }

    if (allCategories.isNotEmpty) {
      final previousIds = allCategories.map((category) => category.id).toSet();
      _recentCategoryIds = {
        for (final category in categories)
          if (!previousIds.contains(category.id)) category.id,
        ..._recentCategoryIds,
      };
      _recentCategoryIds.retainAll(categories.map((category) => category.id));
    }
    allCategories.assignAll(categories);

    _publishJobsBadge();
  }

  List<JobCategory> homeCategoryPreview(int limit) {
    if (_recentCategoryIds.isEmpty) return allCategories.take(limit).toList();
    final byId = {for (final category in allCategories) category.id: category};
    return [
      ..._recentCategoryIds.map((id) => byId[id]).whereType<JobCategory>(),
      ...allCategories.where((category) => !_recentCategoryIds.contains(category.id)),
    ].take(limit).toList();
  }

  static bool _sameCategory(JobCategory a, JobCategory b) {
    Object details(SubcategoryModel s) =>
        (s.id, s.name, s.slug, s.image, s.jobCategoryId);

    return (a.id, a.name, a.nameEn, a.slug, a.image) ==
            (b.id, b.name, b.nameEn, b.slug, b.image) &&
        a.subcategories.length == b.subcategories.length &&
        a.subcategories.indexed.every(
          (entry) => details(entry.$2) == details(b.subcategories[entry.$1]),
        );
  }

  Future<void> fetchAboutSection() async {
    try {
      isAboutLoading.value = true;
      final response = await ApiService()
          .get(ApiConfig.appFeaturesEndpoint)
          .timeout(const Duration(seconds: 20));
      if (response is Map &&
          response['success'] == true &&
          response['data'] is Map) {
        aboutSection.value = AppAboutSection.fromJson(
          Map<String, dynamic>.from(response['data'] as Map),
        );
      }
    } catch (_) {
      // About section is non-critical; keep fallback UI
    } finally {
      isAboutLoading.value = false;
    }
  }

  void refreshFromStorage() {
    final storage = UserStorage();
    userName.value = storage.displayName;
    profilePhoto.value = storage.profilePhoto;
    newJobNotificationsEnabled.value = storage.newJobNotificationsEnabled;
    if (_selectedCategoriesScope != _categoriesScope) {
      unawaited(fetchCategories());
    }
  }

  Future<void> fetchProfileCompletion() async {
    final userType = UserStorage().userType.toLowerCase();
    if (userType != 'educated') {
      isProfileComplete.value = true;
      profileCompletionPercent.value = 100;
      profileFirstMissingRoute.value = null;
      isProfileCompletionLoading.value = false;
      return;
    }

    try {
      isProfileCompletionLoading.value = true;
      final result = await ProfileCompletionService.check(ApiService());
      isProfileComplete.value = result.isComplete;
      profileCompletionPercent.value = result.percentComplete;
      profileFirstMissingRoute.value = result.firstMissingRoute;
      if (result.isComplete) {
        profileCardDismissed.value = false;
      }
    } catch (_) {
      // Non-critical: keep last known values
    } finally {
      isProfileCompletionLoading.value = false;
    }
  }

  void dismissProfileCard() {
    profileCardDismissed.value = true;
  }

  Future<void> openProfileCompletion() async {
    AppUtils.showLoadingDialog(message: AppUtils.tr('checking_profile'));
    try {
      final result = await ProfileCompletionService.check(ApiService()).timeout(
        const Duration(seconds: 20),
      );
      isProfileComplete.value = result.isComplete;
      profileCompletionPercent.value = result.percentComplete;
      profileFirstMissingRoute.value = result.firstMissingRoute;
      if (result.isComplete) return;
      ProfileCompletionFlow.start(
        result.missingSectionKeys,
        missingFieldsBySection: result.missingFieldsBySection,
      );
      await fetchProfileCompletion();
    } catch (_) {
      final route = profileFirstMissingRoute.value ?? Routes.account;
      await Get.toNamed(route);
      await fetchProfileCompletion();
    } finally {
      AppUtils.closeDialog();
    }
  }

  Future<void> refreshAll() async {
    refreshFromStorage();
    _premium?.syncFromStorage();
    await Future.wait([
      fetchBanners(),
      fetchCategories(forceRefresh: true),
      fetchAboutSection(),
      fetchProfileCompletion(),
      fetchHomeJobsBadge(),
      refreshNotificationCount(),
      refreshApplicationActivity(),
      if (_premium != null) _premium!.loadExpiryAlert(),
    ]);
  }

  Future<void> openJobRequestForm() async {
    final ok = await ProfileGate.ensureCanProceed(
      descriptionKey: 'complete_profile_required_desc',
    );
    if (!ok) return;
    AppUtils.hideKeyboard();
    if (Get.isRegistered<SearchJobsController>()) {
      Get.find<SearchJobsController>().setSearchTabActive(false);
    }
    Get.toNamed(Routes.jobRequestForm);
  }

  /// After Job Request form Back — return to Home, close keyboard.
  void onJobRequestFormClosed() {
    AppUtils.hideKeyboard();
    if (Get.isRegistered<SearchJobsController>()) {
      Get.find<SearchJobsController>().setSearchTabActive(false);
    }
    // Back from request form → Home tab.
    tabIndex.value = 0;
    if (Get.isRegistered<MyJobRequestsController>()) {
      Get.find<MyJobRequestsController>().fetchRequests();
    }
    Future<void>.delayed(const Duration(milliseconds: 80), AppUtils.hideKeyboard);
    Future<void>.delayed(
      const Duration(milliseconds: 220),
      AppUtils.hideKeyboard,
    );
  }

  void openSearchFromHome() => changeTab(1);

  void changeTab(int index) {
    // Nav order: Home | Search | Request | My Jobs | Account
    final openingSearch = index == 1;
    AppUtils.hideKeyboard();

    if (Get.isRegistered<CategoryJobsController>()) {
      Get.find<CategoryJobsController>().blurSearchField();
    }

    // Update tab first so Search focus guards see the correct index.
    tabIndex.value = index;

    if (Get.isRegistered<SearchJobsController>()) {
      Get.find<SearchJobsController>().setSearchTabActive(
        openingSearch,
        requestFocus: openingSearch,
      );
    }

    if (index == 0) {
      fetchProfileCompletion();
      refreshJobsBadgeNow();
      refreshNotificationCount();
      unawaited(refreshApplicationActivity());
      unawaited(fetchCategories(forceRefresh: true));
      return;
    }
    if (index == 2) {
      // Nearby opens request form; keep Home selected so Back lands on Home.
      tabIndex.value = 0;
      if (Get.isRegistered<MyJobRequestsController>()) {
        Get.find<MyJobRequestsController>().fetchRequests();
      }
      openJobRequestForm();
      return;
    }
    if (index == 3) {
      if (Get.isRegistered<MyJobsController>()) {
        Get.find<MyJobsController>().fetchApplications();
      }
      if (Get.isRegistered<MyJobRequestsController>()) {
        Get.find<MyJobRequestsController>().fetchRequests();
      }
    }
    if (index == 4 && Get.isRegistered<AccountController>()) {
      Get.find<AccountController>().refreshFromStorage();
    }
  }

  @override
  void onClose() {
    _badgePollTimer?.cancel();
    _applicationActivityTimer?.cancel();
    super.onClose();
  }
}
