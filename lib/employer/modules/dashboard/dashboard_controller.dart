import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/banner_model.dart';
import '../../models/employer_about_model.dart';
import '../../models/home_job_activity.dart';
import '../../models/job_model.dart';
import '../../models/job_shortlist_state.dart';
import '../../models/notification_model.dart';
import '../../repositories/banner_repository.dart';
import '../../repositories/employer_features_repository.dart';
import '../../repositories/hired_employer_repository.dart';
import '../../repositories/job_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/user_requirement_repository.dart';
import '../../storage/app_preferences.dart';
import '../../utils/profile_sync.dart';
import '../../widgets/common_dialog.dart';
import '../jobs/jobs_controller.dart';

class DashboardController extends BaseController {
  static DashboardController get to => Get.find();

  final _profileRepo = ProfileRepository();
  final _jobRepo = JobRepository();
  final _bannerRepo = BannerRepository();
  final _featuresRepo = EmployerFeaturesRepository();
  final _userReqRepo = UserRequirementRepository();
  final _hiredRepo = HiredEmployerRepository();
  late final shortlists = JobShortlistState(fetchCardCount: (jobId) async {
    if (isClosed || !AppPreferences.isLoggedIn()) return null;
    final count = await _jobRepo.getShortlistCount(jobId);
    if (isClosed || !AppPreferences.isLoggedIn()) return null;
    if (count != null) {
      _observeActivityCount(
        jobId,
        _activityJobTitle(jobId),
        JobActivityStage.shortlisted,
        count,
      );
    }
    return count;
  });

  late final _activityEmployerId = AppPreferences.getUserId();
  late final _activity = HomeJobActivityTracker(
    _activityEmployerId == null
        ? null
        : AppPreferences.getHomeJobActivity(_activityEmployerId!),
  );
  final homeJobActivity = Rxn<HomeJobActivity>();
  final _homeHiredCounts = <String, int>{}.obs;
  int _activityDashboardRequest = 0;

  final _stats = Rxn<DashboardModel>();
  final _activeJobs = <Map<String, dynamic>>[].obs;
  final _inactiveJobs = <Map<String, dynamic>>[].obs;
  final _employerData = Rxn<Map<String, dynamic>>();
  final _hasNextPage = false.obs;
  int _currentPage = 1;

  /// True while each home stat total is fetching (per-card number loader).
  final isActiveCountLoading = true.obs;
  final isInactiveCountLoading = true.obs;
  final isRequestsCountLoading = true.obs;
  final isHiredCountLoading = true.obs;

  /// Home jobs filter: 'active' | 'inactive'
  final homeJobsTab = 'active'.obs;
  final isHomeJobsLoading = false.obs;

  // ── Banners ─────────────────────────────────────────────────────────────
  final banners = <BannerModel>[].obs;
  final isBannerLoading = false.obs;
  final currentBannerIndex = 0.obs;
  /// Non-reactive: pause autoplay while home is flinging so banner
  /// animateToPage doesn't fight vertical scroll (screen "shake").
  DateTime? _bannerPausedUntil;
  /// Optional hook for the banner carousel to cancel in-flight page animation.
  VoidCallback? onDashboardUserScroll;
  bool get isBannerAutoPlayPaused =>
      _bannerPausedUntil != null &&
      DateTime.now().isBefore(_bannerPausedUntil!);

  /// Extends the autoplay pause window. Set [interruptBanner] only on scroll
  /// start — calling jumpToPage on every scroll update would itself jank.
  void noteDashboardScroll({bool interruptBanner = false}) {
    // Long enough to outlast typical flings on 90/120Hz OEM devices (Poco).
    _bannerPausedUntil =
        DateTime.now().add(const Duration(milliseconds: 1600));
    if (interruptBanner) onDashboardUserScroll?.call();
  }

  // ── About / features (GET /employer/features) ────────────────────────────
  final employerAbout = Rxn<EmployerAboutModel>();
  final isAboutLoading = false.obs;

  // ── Filter state ────────────────────────────────────────────────────────
  final filterOptions = Rxn<Map<String, dynamic>>();
  final isFilterActive = false.obs;

  DashboardModel? get stats => _stats.value;
  List<Map<String, dynamic>> get activeJobs => _activeJobs;
  List<Map<String, dynamic>> get inactiveJobs => _inactiveJobs;
  List<Map<String, dynamic>> get displayedHomeJobs =>
      homeJobsTab.value == 'inactive' ? _inactiveJobs : _activeJobs;
  int shortlistedCountFor(String jobId) {
    for (final job in [..._activeJobs, ..._inactiveJobs]) {
      if (job['id']?.toString() == jobId) {
        return shortlists.countFor(jobId, JobModel.shortlistedCountFromMap(job));
      }
    }
    return shortlists.countFor(jobId, 0);
  }

  Map<String, dynamic>? get employerData => _employerData.value;
  bool get hasNextPage => _hasNextPage.value;

  bool get hasHomeContent => _activeJobs.isNotEmpty || _stats.value != null;

  String get displayName =>
      (_employerData.value?['display_name'] as String?) ??
      (AppPreferences.getUserData()?['display_name'] as String?) ??
      TKeys.employer.tr;

  String get greetingText =>
      (_employerData.value?['greeting'] as String?) ??
      (AppPreferences.getUserData()?['greeting'] as String?) ??
      TKeys.helloGreeting.tr;

  String? get companyLogo =>
      (_employerData.value?['company_logo'] as String?) ??
      (AppPreferences.getUserData()?['company_logo'] as String?);

  @override
  void onInit() {
    super.onInit();
    final cached = AppPreferences.getUserData();
    if (cached != null) _employerData.value = cached;
    homeJobActivity.value = _activity.next;
    loadDashboard();
  }

  String _activityJobTitle(String jobId) {
    for (final job in [..._activeJobs, ..._inactiveJobs]) {
      if (job['id']?.toString() == jobId) return job['title']?.toString() ?? '';
    }
    return '';
  }

  bool get _canTrackActivity =>
      !isClosed &&
      AppPreferences.isLoggedIn() &&
      _activityEmployerId == AppPreferences.getUserId();

  void recordJobActivity(
    String jobId,
    String applicationId,
    JobActivityStage stage, {
    String jobTitle = '',
    int? countBeforeAction,
  }) {
    if (!_canTrackActivity) return;
    if (_activity.record(
      jobId: jobId,
      jobTitle: jobTitle.isEmpty ? _activityJobTitle(jobId) : jobTitle,
      stage: stage,
      applicationId: applicationId,
      countBeforeAction: countBeforeAction,
    )) {
      if (stage == JobActivityStage.hired) _syncHomeHiredCount(jobId);
      _publishActivity();
    }
  }

  int homeActivityCount(String jobId, JobActivityStage stage) =>
      _activity.countFor(jobId, stage);

  int homeHiredCountFor(Map<String, dynamic> job) {
    final jobId = job['id']?.toString() ?? '';
    final tracked = _homeHiredCounts[jobId] ??
        homeActivityCount(jobId, JobActivityStage.hired);
    final listed = JobModel.hiredCountFromMap(job);
    return listed > tracked ? listed : tracked;
  }

  void _syncHomeHiredCount(String jobId) {
    final count = homeActivityCount(jobId, JobActivityStage.hired);
    if (_homeHiredCounts[jobId] != count) _homeHiredCounts[jobId] = count;
  }

  void observeHomeHiredCount(String jobId, int count, {String? title}) {
    _observeActivityCount(
      jobId,
      title ?? _activityJobTitle(jobId),
      JobActivityStage.hired,
      count,
    );
  }

  HomeJobActivity? get nextIncomingApplication {
    if (homeJobActivity.value == null || !_canTrackActivity) return null;
    return _activity.nextForStage(JobActivityStage.applied);
  }

  bool acknowledgeIncomingApplication(HomeJobActivity activity) {
    if (!_canTrackActivity ||
        activity.stage != JobActivityStage.applied ||
        !_activity.dismiss(activity)) {
      return false;
    }
    _publishActivity();
    return true;
  }

  bool dismissHomeJobActivity(HomeJobActivity activity) {
    if (!identical(_activity.next, activity)) return false;
    _activity.dismissNext();
    _publishActivity();
    return true;
  }

  void _publishActivity() {
    final next = _activity.next;
    if (next != null && identical(homeJobActivity.value, next)) {
      // The displayed job can have new totals while the queued event stays first.
      homeJobActivity.refresh();
    } else {
      homeJobActivity.value = next;
    }
    final employerId = _activityEmployerId;
    if (employerId != null) {
      AppPreferences.saveHomeJobActivity(employerId, _activity.toJson());
    }
  }

  void _observeActivityCount(
    String jobId,
    String title,
    JobActivityStage stage,
    int count,
  ) {
    if (!_canTrackActivity) return;
    if (_activity.observe(
      jobId: jobId,
      jobTitle: title,
      stage: stage,
      count: count,
      allowDecrease: false,
    )) {
      if (stage == JobActivityStage.hired) _syncHomeHiredCount(jobId);
      _publishActivity();
    }
  }

  void _observeJobActivity(Iterable<Map<String, dynamic>> jobs) {
    if (!_canTrackActivity) return;
    var changed = false;
    for (final job in jobs) {
      final jobId = job['id']?.toString() ?? '';
      final title = job['title']?.toString() ?? '';
      final shortlist = JobModel.shortlistedCountFromMap(job);
      final counts = {
        JobActivityStage.applied: JobModel.applicationsCountFromMap(job),
        if (shortlist > 0) JobActivityStage.shortlisted: shortlist,
        JobActivityStage.hired: JobModel.hiredCountFromMap(job),
      };
      for (final entry in counts.entries) {
        if (_activity.observe(
          jobId: jobId,
          jobTitle: title,
          stage: entry.key,
          count: entry.value,
          allowDecrease: entry.key == JobActivityStage.applied,
        )) {
          if (entry.key == JobActivityStage.hired) _syncHomeHiredCount(jobId);
          changed = true;
        }
      }
    }
    if (changed) _publishActivity();
  }

  Future<void> loadBanners() async {
    if (banners.isEmpty) isBannerLoading.value = true;
    try {
      // Employer app: only type=employer banners. Retry once on a transient fail.
      final result = await () async {
        try {
          return await _bannerRepo.getBanners(type: 'employer');
        } catch (_) {
          return _bannerRepo.getBanners(type: 'employer');
        }
      }();
      if (result.success && result.data != null) {
        final items = result.data!
            .where((b) => b.type.isEmpty || b.type == 'employer')
            .where((b) => (b.image ?? '').trim().isNotEmpty)
            .toList();
        if (!_sameBanners(banners, items)) {
          banners.assignAll(items);
        }
        if (currentBannerIndex.value >= items.length) {
          currentBannerIndex.value = 0;
        }
      }
    } catch (_) {
      // Keep the last successful banners so a 403/network blip does not wipe them.
    } finally {
      isBannerLoading.value = false;
    }
  }

  Future<void> loadEmployerAbout() async {
    isAboutLoading.value = true;
    try {
      final result = await _featuresRepo.getEmployerAbout();
      if (result.success && result.data != null) {
        final next = result.data!;
        if (!_sameAbout(employerAbout.value, next)) {
          employerAbout.value = next;
        }
      }
    } catch (_) {
      // About section is non-critical; keep fallback copy.
    } finally {
      isAboutLoading.value = false;
    }
  }

  Future<void>? _dashboardLoad;
  Future<void>? _activityRefresh;

  Future<void> refreshHomeJobActivity({String? notifiedJobId}) async {
    if (!_canTrackActivity) return;
    final pending = _activityRefresh;
    if (pending != null) {
      if (notifiedJobId == null) return pending;
      await pending;
      // A push can arrive while a request is reading the previous snapshot.
      return refreshHomeJobActivity(notifiedJobId: notifiedJobId);
    }

    final refresh = _refreshHomeJobActivity(notifiedJobId);
    _activityRefresh = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_activityRefresh, refresh)) _activityRefresh = null;
    }
  }

  Future<void> _refreshHomeJobActivity(String? notifiedJobId) async {
    try {
      await _dashboardLoad;
      if (!_canTrackActivity) return;
      final request = ++_activityDashboardRequest;
      final perPage = _activeJobs.length.clamp(15, 50);
      final result = await _profileRepo.getEmployerDashboard(perPage: perPage);
      if (!_canTrackActivity || request != _activityDashboardRequest) return;
      final active = result.data?['active_jobs'];
      final items = active is Map ? active['items'] : null;
      final jobs = result.success && items is List
          ? items.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      _observeJobActivity(jobs);
      _updateHomeApplicationCounts(jobs);

      if (notifiedJobId == null ||
          jobs.any((job) => job['id']?.toString() == notifiedJobId)) {
        return;
      }

      // A push may refer to a job outside the current Home preview.
      final detail = await _jobRepo.getJobDetails(notifiedJobId, perPage: 1);
      final job = detail.data?['job'];
      if (_canTrackActivity && request == _activityDashboardRequest &&
          detail.success && job is Map<String, dynamic>) {
        final updated = {
          ...job,
          'id': notifiedJobId,
          'hired_count': JobModel.hiredCountFromDetail(detail.data!),
        };
        _observeJobActivity([updated]);
        _updateHomeApplicationCounts([updated]);
      }
    } catch (_) {
      // A background refresh keeps the last successful Home data on screen.
    }
  }

  void _updateHomeApplicationCounts(List<Map<String, dynamic>> jobs) {
    final byId = {for (final job in jobs) job['id']?.toString(): job};
    for (var i = 0; i < _activeJobs.length; i++) {
      final current = _activeJobs[i];
      final fresh = byId[current['id']?.toString()];
      if (fresh == null) continue;
      final count = JobModel.applicationsCountFromMap(fresh);
      if (count == JobModel.applicationsCountFromMap(current)) continue;
      _activeJobs[i] = {
        ...current,
        'applicants_count': count,
        'applicants_label': fresh['applicants_label'],
      };
    }
  }

  Future<void> loadDashboard({bool showLoading = true}) async {
    final existing = _dashboardLoad;
    if (existing != null) return existing;
    final load = _loadDashboard(showLoading: showLoading);
    _dashboardLoad = load;
    try {
      await load;
    } finally {
      if (identical(_dashboardLoad, load)) _dashboardLoad = null;
    }
  }

  Future<void> _loadDashboard({bool showLoading = true}) async {
    // After logout, in-flight / delayed refresh must not call API (401 → login bounce).
    if (!AppPreferences.isLoggedIn()) return;

    _currentPage = 1;
    final activityRequest = ++_activityDashboardRequest;
    final hasCachedData = _activeJobs.isNotEmpty || _stats.value != null;
    if (showLoading || !hasCachedData) {
      setLoading();
    }

    // Keep the numbers on screen during a refresh. Flipping every card back
    // to a spinner changes home height and yanks the scroll position.
    if (_stats.value == null) {
      _markStatCountsLoading();
    }
    // Fetch counts in parallel with dashboard so numbers fill in ASAP.
    final countsFuture = _loadHomeStatCounts();
    // Load banners + about section in parallel with dashboard.
    final sideFutures = Future.wait([loadBanners(), loadEmployerAbout()]);
    try {
      final result = await _profileRepo.getEmployerDashboard(page: 1);
      if (!AppPreferences.isLoggedIn()) return;
      if (result.success && result.data != null) {
        final data = result.data!;
        final employer = data['employer'] as Map<String, dynamic>?;
        final statsJson = data['stats'] as Map<String, dynamic>?;
        final activeJobsData = data['active_jobs'] as Map<String, dynamic>?;
        final items = (activeJobsData?['items'] as List<dynamic>?) ?? [];
        final pagination = activeJobsData?['pagination'] as Map<String, dynamic>?;

        if (employer != null) {
          // Normalise keys; merge with cache so city/tehsil autofill is not wiped
          // when dashboard API omits nested location objects.
          final normalized = ProfileSync.normalizeLocationFields({
            ...employer,
            'name': employer['display_name'] ?? employer['name'],
            'full_name': employer['display_name'] ?? employer['full_name'],
            'display_name': employer['display_name'],
            'email': employer['email'],
            'mobile': employer['mobile'],
            'mobile_display': employer['mobile_display'],
            'address': employer['address'],
            'city_id': employer['city_id'] ??
                (employer['city'] is Map
                    ? (employer['city'] as Map)['id']
                    : null),
            'locality_id': employer['locality_id'] ??
                employer['tehsil_id'] ??
                employer['village_id'] ??
                (employer['locality'] is Map
                    ? (employer['locality'] as Map)['id']
                    : null) ??
                (employer['tehsil'] is Map
                    ? (employer['tehsil'] as Map)['id']
                    : null),
            'city': employer['city'],
            'locality': employer['locality'] ??
                employer['tehsil'] ??
                employer['village'],
            'tehsil': employer['tehsil'] ?? employer['locality'],
            'tehsil_id': employer['tehsil_id'] ?? employer['locality_id'],
            'locality_type': employer['locality_type'],
            'profile_photo':
                employer['profile_photo'] ?? employer['company_logo'],
            'company_logo': employer['company_logo'],
          });
          final merged = ProfileSync.mergeUserData(
            AppPreferences.getUserData(),
            normalized,
          );
          _employerData.value = merged;
          AppPreferences.saveUserData(merged);
        }
        if (statsJson != null) {
          final parsed = DashboardModel.fromJson(statsJson);
          final current = _stats.value;
          // Keep any counts already filled by parallel count APIs.
          _stats.value = DashboardModel(
            totalActiveJobs: parsed.totalActiveJobs,
            totalInactiveJobs:
                current?.totalInactiveJobs ?? parsed.totalInactiveJobs,
            totalUserRequestedJobs: current?.totalUserRequestedJobs ??
                parsed.totalUserRequestedJobs,
            totalHiredStaff:
                current?.totalHiredStaff ?? parsed.totalHiredStaff,
          );
          // Active count is available from dashboard stats immediately.
          isActiveCountLoading.value = false;
        } else {
          _stats.value ??= const DashboardModel();
        }
        if (activityRequest == _activityDashboardRequest) {
          _observeJobActivity(items.whereType<Map<String, dynamic>>());
        }
        final nextJobs = _parseActiveJobItems(items);
        if (!_sameJobs(_activeJobs, nextJobs)) {
          _activeJobs.assignAll(nextJobs);
        }

        final lastPage = pagination?['last_page'] as int? ?? 1;
        _hasNextPage.value = _currentPage < lastPage;

        if (_activeJobs.isEmpty && _stats.value == null) {
          setEmpty();
        } else {
          setSuccess();
        }

        if (homeJobsTab.value == 'inactive') {
          await loadInactiveJobs();
        }
        await countsFuture;
      } else {
        _clearStatCountLoaders();
        setError(result.message);
      }
    } catch (e) {
      _clearStatCountLoaders();
      if (!AppPreferences.isLoggedIn()) return;
      handleException(e);
    } finally {
      await sideFutures;
    }
  }

  void _markStatCountsLoading() {
    isActiveCountLoading.value = true;
    isInactiveCountLoading.value = true;
    isRequestsCountLoading.value = true;
    isHiredCountLoading.value = true;
  }

  void _clearStatCountLoaders() {
    isActiveCountLoading.value = false;
    isInactiveCountLoading.value = false;
    isRequestsCountLoading.value = false;
    isHiredCountLoading.value = false;
  }

  /// Loads each total independently so cards fill in one-by-one.
  Future<void> _loadHomeStatCounts() async {
    if (!AppPreferences.isLoggedIn()) {
      _clearStatCountLoaders();
      return;
    }

    await Future.wait([
      _loadJobsCounts(),
      _loadUserRequestCount(),
      _loadHiredStaffCount(),
    ]);
  }

  Future<void> _loadJobsCounts() async {
    try {
      final jobsResult = await _jobRepo.getJobs(page: 1, perPage: 1);
      if (!AppPreferences.isLoggedIn()) return;
      final activeFromApi = jobsResult.extra?['active'] as int?;
      final inactiveFromApi = jobsResult.extra?['inactive'] as int?;
      final current = _stats.value ?? const DashboardModel();
      _stats.value = current.copyWith(
        totalActiveJobs: activeFromApi ?? current.totalActiveJobs,
        totalInactiveJobs: inactiveFromApi ?? current.totalInactiveJobs,
      );
    } catch (_) {
      // Keep existing values.
    } finally {
      isActiveCountLoading.value = false;
      isInactiveCountLoading.value = false;
    }
  }

  Future<void> _loadUserRequestCount() async {
    try {
      final result =
          await _userReqRepo.getUserRequirements(page: 1, perPage: 1);
      if (!AppPreferences.isLoggedIn()) return;
      final current = _stats.value ?? const DashboardModel();
      _stats.value = current.copyWith(
        totalUserRequestedJobs: result.totalCount,
      );
    } catch (_) {
      // Keep existing values.
    } finally {
      isRequestsCountLoading.value = false;
    }
  }

  Future<void> _loadHiredStaffCount() async {
    try {
      final result = await _hiredRepo.getHiredEmployers(page: 1, perPage: 1);
      if (!AppPreferences.isLoggedIn()) return;
      final current = _stats.value ?? const DashboardModel();
      _stats.value = current.copyWith(
        totalHiredStaff: result.totalCount,
      );
    } catch (_) {
      // Keep existing values.
    } finally {
      isHiredCountLoading.value = false;
    }
  }

  /// Call after a personal-info update so the header rebuilds immediately.
  void applyPersonalUpdate({
    required String name,
    String? profilePhoto,
    String? address,
    int? cityId,
    int? localityId,
    Map<String, dynamic>? city,
    Map<String, dynamic>? locality,
  }) {
    final current = Map<String, dynamic>.from(
      _employerData.value ?? AppPreferences.getUserData() ?? {},
    );
    current['display_name'] = name;
    current['name'] = name;
    current['full_name'] = name;
    if (address != null) current['address'] = address;
    if (cityId != null) current['city_id'] = cityId;
    if (localityId != null) current['locality_id'] = localityId;
    if (city != null) current['city'] = city;
    if (locality != null) {
      current['locality'] = locality;
      current['tehsil'] = locality;
    }
    if (localityId != null) current['tehsil_id'] = localityId;
    if (profilePhoto != null && profilePhoto.isNotEmpty) {
      current['profile_photo'] = profilePhoto;
      current['company_logo'] = profilePhoto;
    }
    _employerData.value = current;
    AppPreferences.saveUserData(current);
  }

  /// Call after a company profile update (logo / company name).
  void applyCompanyUpdate({String? companyName, String? logoUrl}) {
    final current = Map<String, dynamic>.from(
      _employerData.value ?? AppPreferences.getUserData() ?? {},
    );
    if (companyName != null && companyName.isNotEmpty) {
      current['company_name'] = companyName;
    }
    if (logoUrl != null && logoUrl.isNotEmpty) {
      current['company_logo'] = logoUrl;
      current['profile_photo'] = logoUrl;
    }
    _employerData.value = current;
    AppPreferences.saveUserData(current);
  }

  Future<void> toggleJobStatus(String jobId, bool currentlyActive) async {
    Map<String, dynamic>? source;
    for (final j in [..._activeJobs, ..._inactiveJobs]) {
      if ((j['id'] ?? '').toString() == jobId) {
        source = j;
        break;
      }
    }
    if (source != null && JobModel.isPermanentlyClosedFromMap(source)) {
      return;
    }

    final newActive = !currentlyActive;
    try {
      final result = await _jobRepo.toggleJobStatus(jobId, newActive);
      if (result.success) {
        if (!newActive) {
          // Deactivated — remove from active, optionally keep inactive list fresh
          Map<String, dynamic>? moved;
          final idx = _activeJobs.indexWhere(
            (j) => (j['id'] ?? '').toString() == jobId,
          );
          if (idx != -1) {
            moved = Map<String, dynamic>.from(_activeJobs[idx]);
            moved['is_active'] = false;
            moved['job_state'] = 'inactive';
            moved['inactive_reason'] = 'manually_closed';
            moved['is_vacancies_filled'] = false;
            _activeJobs.removeAt(idx);
          }
          if (moved != null) {
            _inactiveJobs.insert(0, moved);
          }
          if (_activeJobs.isEmpty &&
              homeJobsTab.value == 'active' &&
              _stats.value == null) {
            setEmpty();
          }
        } else {
          // Activated — move from inactive to active
          Map<String, dynamic>? moved;
          final idx = _inactiveJobs.indexWhere(
            (j) => (j['id'] ?? '').toString() == jobId,
          );
          if (idx != -1) {
            moved = Map<String, dynamic>.from(_inactiveJobs[idx]);
            moved['is_active'] = true;
            moved['job_state'] = 'active';
            moved['inactive_reason'] = null;
            moved['is_vacancies_filled'] = false;
            _inactiveJobs.removeAt(idx);
          }
          if (moved != null) {
            _activeJobs.insert(0, moved);
          } else {
            await loadDashboard(showLoading: false);
          }
        }
        if (Get.isRegistered<JobsController>()) {
          Get.find<JobsController>().loadJobs();
        }
        showSuccess(result.message.isNotEmpty
            ? result.message
            : newActive
                ? 'Job marked as active.'
                : 'Job marked as inactive.');
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  /// Called by JobsController to keep Home in sync without a full reload.
  void syncJobStatus(String jobId, bool isNowActive) {
    if (!isNowActive) {
      Map<String, dynamic>? moved;
      final idx = _activeJobs.indexWhere(
        (j) => (j['id'] ?? '').toString() == jobId,
      );
      if (idx != -1) {
        moved = Map<String, dynamic>.from(_activeJobs[idx]);
        moved['is_active'] = false;
        _activeJobs.removeAt(idx);
      }
      if (moved != null) {
        final exists = _inactiveJobs.any(
          (j) => (j['id'] ?? '').toString() == jobId,
        );
        if (!exists) _inactiveJobs.insert(0, moved);
      }
    } else {
      Map<String, dynamic>? moved;
      final idx = _inactiveJobs.indexWhere(
        (j) => (j['id'] ?? '').toString() == jobId,
      );
      if (idx != -1) {
        moved = Map<String, dynamic>.from(_inactiveJobs[idx]);
        moved['is_active'] = true;
        _inactiveJobs.removeAt(idx);
      }
      if (moved != null) {
        final exists = _activeJobs.any(
          (j) => (j['id'] ?? '').toString() == jobId,
        );
        if (!exists) _activeJobs.insert(0, moved);
      } else {
        loadDashboard(showLoading: false);
      }
    }
  }

  Future<void> setHomeJobsTab(String tab) async {
    if (homeJobsTab.value == tab) return;
    homeJobsTab.value = tab;
    if (tab == 'inactive') {
      await loadInactiveJobs();
    } else if (_activeJobs.isEmpty) {
      await loadDashboard(showLoading: false);
    }
  }

  Future<void> loadInactiveJobs({bool refresh = true}) async {
    if (!AppPreferences.isLoggedIn()) return;
    if (refresh) {
      isHomeJobsLoading.value = true;
      _currentPage = 1;
    }
    try {
      final result = await _jobRepo.getJobs(
        tab: 'inactive',
        page: _currentPage,
        perPage: 15,
      );
      if (!AppPreferences.isLoggedIn()) return;
      final items = result.data
          .where((job) => !job.isDraft)
          .map((j) => {
                'id': j.id,
                'title': j.title,
                'category_tag': j.categoryTag,
                'category_name_parent': j.category,
                'is_active': j.isActive,
                'status': j.status,
                'job_state': j.jobState,
                'job_state_label': j.jobStateLabel,
                'inactive_reason': j.inactiveReason,
                'is_vacancies_filled': j.isVacanciesFilled,
                'hired_count': j.hiredCount,
                'remaining_openings': j.remainingOpenings,
                'number_of_openings': j.openings,
                'location_display': j.locationDisplay,
                'location': j.location,
                'salary_display': j.salaryRange,
                'salary_range': j.salaryRange,
                'applicants_label': j.applicantsLabel,
                'applicants_count': j.applicationsCount,
                'shortlisted_count': j.shortlistedCount,
                'company_logo': j.companyLogo,
                'company_name': j.companyName,
                'display_date': j.displayDate,
              })
          .toList();
      _observeJobActivity(items);
      if (refresh) {
        _inactiveJobs.assignAll(items);
      } else {
        _inactiveJobs.addAll(items);
      }
      _hasNextPage.value = result.hasNextPage;
      setSuccess();
    } catch (e) {
      if (!AppPreferences.isLoggedIn()) return;
      handleException(e);
    } finally {
      isHomeJobsLoading.value = false;
    }
  }

  Future<void> duplicateJob(String jobId) async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.duplicateJobDialogTitle.tr,
      message: TKeys.duplicateJobDialogMessage.tr,
      confirmLabel: TKeys.yesDuplicate.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final result = await _jobRepo.duplicateJobById(jobId);
      if (result.success) {
        showSuccess(result.message.isNotEmpty
            ? result.message
            : TKeys.jobDuplicatedSuccessLong.tr);
        await loadDashboard();
        if (Get.isRegistered<JobsController>()) {
          Get.find<JobsController>().loadJobs();
        }
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> loadMore() async {
    if (!_hasNextPage.value) return;
    if (homeJobsTab.value == 'inactive') {
      _currentPage++;
      await loadInactiveJobs(refresh: false);
      return;
    }
    _currentPage++;
    try {
      final result = await _profileRepo.getEmployerDashboard(page: _currentPage);
      if (result.success && result.data != null) {
        final data = result.data!;
        final activeJobsData = data['active_jobs'] as Map<String, dynamic>?;
        final items = (activeJobsData?['items'] as List<dynamic>?) ?? [];
        final pagination = activeJobsData?['pagination'] as Map<String, dynamic>?;
        _observeJobActivity(items.whereType<Map<String, dynamic>>());
        _activeJobs.addAll(_parseActiveJobItems(items));
        final lastPage = pagination?['last_page'] as int? ?? 1;
        _hasNextPage.value = _currentPage < lastPage;
      }
    } catch (e) {
      // silently ignore pagination errors
      _currentPage--;
    }
  }

  bool _sameBanners(List<BannerModel> current, List<BannerModel> next) {
    if (current.length != next.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i].id != next[i].id || current[i].image != next[i].image) {
        return false;
      }
    }
    return true;
  }

  bool _sameAbout(EmployerAboutModel? current, EmployerAboutModel next) {
    if (current == null) return false;
    if (current.title != next.title ||
        current.subtitle != next.subtitle ||
        current.description != next.description ||
        current.features.length != next.features.length) {
      return false;
    }
    for (var i = 0; i < current.features.length; i++) {
      final a = current.features[i];
      final b = next.features[i];
      if (a.id != b.id ||
          a.title != b.title ||
          a.description != b.description ||
          a.image != b.image) {
        return false;
      }
    }
    return true;
  }

  bool _sameJobs(
    List<Map<String, dynamic>> current,
    List<Map<String, dynamic>> next,
  ) {
    if (current.length != next.length) return false;
    for (var i = 0; i < current.length; i++) {
      if ((current[i]['id'] ?? '').toString() !=
              (next[i]['id'] ?? '').toString() ||
          current[i]['is_active'] != next[i]['is_active'] ||
          current[i]['title'] != next[i]['title'] ||
          current[i]['applicants_count'] != next[i]['applicants_count'] ||
          current[i]['shortlisted_count'] != next[i]['shortlisted_count'] ||
          current[i]['hired_count'] != next[i]['hired_count']) {
        return false;
      }
    }
    return true;
  }

  List<Map<String, dynamic>> _parseActiveJobItems(List<dynamic> items) {
    return items
        .whereType<Map>()
        .map((e) => JobModel.normalizeJobMap(Map<String, dynamic>.from(e)))
        .where((job) =>
            !JobModel.isDraftFromMap(job) &&
            !JobModel.isVacanciesFilledFromMap(job))
        .toList();
  }

  // ── Filter ──────────────────────────────────────────────────────────────

  Future<void> loadFilterOptions() async {
    try {
      final result = await _jobRepo.applyFilter(includeOptions: true);
      if (result.success && result.data != null) {
        filterOptions.value =
            result.data!['filter_options'] as Map<String, dynamic>?;
      }
    } catch (_) {}
  }

  Future<void> applyJobFilter({
    String? location,
    int? categoryId,
    int? minSalary,
    int? maxSalary,
    String? jobType,
  }) async {
    setLoading();
    try {
      final result = await _jobRepo.applyFilter(
        location: location,
        categoryId: categoryId,
        minSalary: minSalary,
        maxSalary: maxSalary,
        jobType: jobType,
        includeOptions: false,
      );
      if (result.success && result.data != null) {
        final data = result.data!;
        final items = (data['items'] as List<dynamic>?) ?? [];
        final pagination = data['pagination'] as Map<String, dynamic>?;
        _activeJobs
            .assignAll(items.whereType<Map<String, dynamic>>().toList());
        _hasNextPage.value = false; // filtered results don't paginate
        isFilterActive.value = true;
        if (_activeJobs.isEmpty) {
          setEmpty();
        } else {
          setSuccess();
        }
      } else {
        setError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  void clearFilter() {
    isFilterActive.value = false;
    loadDashboard();
  }
}
