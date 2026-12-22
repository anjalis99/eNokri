import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/application_model.dart';
import '../data/jobs_response_parser.dart';
import '../data/user_storage.dart';

class MyJobsController extends GetxController {
  MyJobsController({ApiService? apiService, UserStorage? storage})
      : _apiService = apiService ?? ApiService(),
        _storage = storage ?? UserStorage();

  final ApiService _apiService;
  final UserStorage _storage;
  final _dismissedStatuses = <String, String>{}.obs;
  late final String _activityUserId = _storage.userId;
  Future<void>? _fetchInProgress;
  Future<void>? _queuedFetch;
  bool _hasLoadedApplications = false;
  List<int> _recentOutcomeIds = [];
  final _shownOutcomePopups = <int, String>{}.obs;

  ApplicationModel? get nextOutcomePopup {
    final current = applications;
    if (current.isEmpty ||
        !_storage.isLoggedIn ||
        _activityUserId != _storage.userId) {
      return null;
    }
    for (final id in _recentOutcomeIds) {
      final application = applicationById(id);
      if (application != null &&
          _employerOutcomes.contains(application.status) &&
          _shownOutcomePopups[id] != application.status &&
          _dismissedStatuses[id.toString()] != application.status) {
        return application;
      }
    }
    return null;
  }

  bool markOutcomePopupShown(ApplicationModel application) {
    final next = nextOutcomePopup;
    if (next?.id != application.id || next?.status != application.status) {
      return false;
    }
    _shownOutcomePopups[application.id] = application.status;
    return true;
  }

  final applications = <ApplicationModel>[].obs;
  final isLoading = false.obs;
  final hasError = false.obs;
  final errorMessage = ''.obs;

  String get _activityKey => 'seeker_application_activity_$_activityUserId';

  ApplicationModel? get nextHomeActivity {
    if (applications.isEmpty ||
        !_storage.isLoggedIn ||
        _activityUserId != _storage.userId) {
      return null;
    }
    return selectHomeActivity(
      applications,
      _dismissedStatuses,
      recentOutcomeIds: _recentOutcomeIds,
    );
  }

  static const _employerOutcomes = {'shortlisted', 'hired', 'rejected'};
  static const _countedStatuses = {'applied', 'shortlisted', 'hired'};

  static ApplicationModel? selectHomeActivity(
    Iterable<ApplicationModel> applications,
    Map<String, String> dismissedStatuses, {
    List<int> recentOutcomeIds = const [],
  }) {
    final eligible = <int, ApplicationModel>{};
    final seenIds = <int>{};
    for (final app in applications) {
      if (app.id <= 0 ||
          !seenIds.add(app.id) ||
          dismissedStatuses[app.id.toString()] == app.status) {
        continue;
      }
      if (app.status == 'applied' || _employerOutcomes.contains(app.status)) {
        eligible[app.id] = app;
      }
    }
    for (final id in recentOutcomeIds) {
      final app = eligible[id];
      if (app != null && _employerOutcomes.contains(app.status)) return app;
    }
    for (final app in eligible.values) {
      if (app.status == 'rejected') return app;
    }
    return eligible.isEmpty ? null : eligible.values.first;
  }

  static List<int> prioritizeChangedOutcomes({
    required Iterable<ApplicationModel> previous,
    required Iterable<ApplicationModel> current,
    required List<int> pendingIds,
  }) {
    final previousStatuses = <int, String>{};
    for (final app in previous) {
      previousStatuses.putIfAbsent(app.id, () => app.status);
    }
    final currentStatuses = <int, String>{};
    for (final app in current) {
      if (app.id > 0) currentStatuses.putIfAbsent(app.id, () => app.status);
    }
    return {
      for (final entry in currentStatuses.entries)
        if (_employerOutcomes.contains(entry.value) &&
            previousStatuses[entry.key] != entry.value)
          entry.key,
      for (final id in pendingIds)
        if (_employerOutcomes.contains(currentStatuses[id])) id,
    }.toList();
  }

  Map<String, int> get homeActivityCounts => countHomeActivities(applications);

  ApplicationModel? applicationById(int id) {
    if (applications.isEmpty || id <= 0) return null;
    return applications.firstWhereOrNull((app) => app.id == id);
  }

  ApplicationModel? applicationForJob(int jobId) =>
      applications.firstWhereOrNull((app) => app.jobId == jobId);

  static Map<String, int> countHomeActivities(
    Iterable<ApplicationModel> applications,
  ) {
    final counts = <String, int>{for (final status in _countedStatuses) status: 0};
    final seenIds = <int>{};
    for (final app in applications) {
      if (app.id <= 0 || !seenIds.add(app.id)) continue;
      if (_countedStatuses.contains(app.status)) {
        counts.update(app.status, (count) => count + 1);
      }
    }
    return counts;
  }

  bool dismissHomeActivity(ApplicationModel app) {
    final current = nextHomeActivity;
    if (current?.id != app.id || current?.status != app.status) return false;
    _recentOutcomeIds.remove(app.id);
    _dismissedStatuses[app.id.toString()] = app.status;
    if (_activityUserId.isNotEmpty) {
      GetStorage().write(_activityKey, Map<String, String>.of(_dismissedStatuses));
    }
    return true;
  }

  @override
  void onInit() {
    super.onInit();
    if (_activityUserId.isNotEmpty) {
      final saved = GetStorage().read<Object>(_activityKey);
      if (saved is Map) {
        _dismissedStatuses.assignAll({
          for (final entry in saved.entries)
            if (entry.key is String && entry.value is String)
              entry.key as String: entry.value as String,
        });
      }
    }
    fetchApplications();
  }

  Future<void> fetchApplications({
    bool silent = false,
    bool afterCurrent = false,
  }) {
    if (isClosed || !_storage.isLoggedIn || _activityUserId != _storage.userId) {
      return Future<void>.value();
    }
    final inProgress = _fetchInProgress;
    if (inProgress != null) {
      if (!afterCurrent) return inProgress;
      // A push may arrive after the current request has read its snapshot.
      return _queuedFetch ??= inProgress.then((_) {
        _queuedFetch = null;
        return fetchApplications(silent: silent);
      });
    }
    return _fetchInProgress = _loadApplications(silent: silent).whenComplete(() {
      _fetchInProgress = null;
    });
  }

  Future<HiredJobDetails?> loadHiredJobDetails(ApplicationModel app) async {
    if (app.status != 'hired' || app.jobId <= 0 ||
        !_storage.isLoggedIn || _activityUserId != _storage.userId) {
      return null;
    }
    final token = _storage.token;
    try {
      final response = await _apiService.getWithAuth(
        ApiConfig.jobDetailEndpoint(app.jobId),
      );
      if (isClosed || token != _storage.token || !_storage.isLoggedIn ||
          _activityUserId != _storage.userId ||
          applicationById(app.id)?.status != 'hired') {
        return null;
      }
      return ApplicationModel.hiredJobDetailsFromResponse(response);
    } on Exception {
      return null;
    } on String {
      // The existing HTTP service reports network errors as strings.
      return null;
    }
  }

  Future<void> _loadApplications({required bool silent}) async {
    final token = _storage.token;
    bool sameSession() => !isClosed && token == _storage.token &&
        _storage.isLoggedIn && _activityUserId == _storage.userId;

    if (!silent) {
      isLoading.value = true;
      hasError.value = false;
      errorMessage.value = '';
    }

    try {
      const perPage = 20;
      final loaded = <ApplicationModel>[];
      var page = 1;
      while (sameSession()) {
        final res = await _apiService.getWithAuth(
          ApiConfig.myApplicationsEndpoint(page: page, perPage: perPage),
        );
        if (!sameSession()) return;
        if (res['success'] != true) {
          if (!silent) {
            hasError.value = true;
            errorMessage.value =
                JobsResponseParser.errorMessage(res) ?? 'something_went_wrong'.tr;
          }
          return;
        }
        final data = res['data'] as Map<String, dynamic>;
        final items = data['items'] as List? ?? const [];
        loaded.addAll(
          items.whereType<Map<String, dynamic>>().map(ApplicationModel.fromJson),
        );

        final pagination = JobsResponseParser.parsePagination(res);
        final reportedPage = JobsResponseParser.asInt(pagination?['current_page']);
        if (items.isEmpty ||
            pagination == null ||
            (reportedPage != null && reportedPage < page) ||
            !JobsResponseParser.hasMorePages(
              pagination,
              page: page,
              receivedCount: items.length,
              perPage: perPage,
            )) {
          if (_hasLoadedApplications) {
            _recentOutcomeIds = prioritizeChangedOutcomes(
              previous: applications,
              current: loaded,
              pendingIds: _recentOutcomeIds,
            );
          }
          _hasLoadedApplications = true;
          applications.assignAll(loaded);
          hasError.value = false;
          errorMessage.value = '';
          return;
        }
        page += 1;
      }
    } catch (_) {
      if (!silent && sameSession()) {
        hasError.value = true;
        errorMessage.value = 'something_went_wrong'.tr;
      }
    } finally {
      if (!silent && !isClosed) isLoading.value = false;
    }
  }

  /// Returns null on success, or an error message string on failure.
  Future<String?> respondToEmployer(int jobId, String message) async {
    try {
      final endpoint = ApiConfig.jobRespondEndpoint(jobId);
      final res = await _apiService.postWithAuth(
        endpoint,
        body: {'message': message},
      );
      if (res['success'] == true) {
        fetchApplications();
        return null; // success
      }
      final apiMsg = res['message'] as String? ?? 'response_send_failed'.tr;
      return apiMsg;
    } catch (e) {
      return e.toString();
    }
  }
}