import 'package:get/get.dart';

import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../../shared/job_activity_notice.dart';
import '../data/job_request_model.dart';
import '../data/job_request_repository.dart';
import '../utils/app_utils.dart';

class MyJobRequestsController extends GetxController {
  final JobRequestRepository _repository;

  MyJobRequestsController({JobRequestRepository? repository})
      : _repository = repository ?? JobRequestRepository();

  final requests = <JobRequestModel>[].obs;
  final isLoading = false.obs;
  final hasError = false.obs;
  final errorMessage = ''.obs;
  final isCancelling = false.obs;
  final _outcomes = <JobRequestModel>[].obs;
  final _statusById = <int, String>{};
  String? _activitySession;
  Future<void>? _requestLoad;

  String? get _session => SessionManager.notificationSessionKey(AccountType.user);

  JobRequestModel? get nextOutcomePopup {
    if (_outcomes.isEmpty || _activitySession != _session) return null;
    return _outcomes.first;
  }

  bool markOutcomePopupShown(JobRequestModel request) {
    if (!identical(nextOutcomePopup, request)) return false;
    _outcomes.removeAt(0);
    return true;
  }

  @override
  void onInit() {
    super.onInit();
    fetchRequests();
  }

  Future<void> fetchRequests({bool silent = false}) {
    if (isClosed) return Future<void>.value();
    return _requestLoad ??= _loadRequests(silent: silent).whenComplete(() {
      _requestLoad = null;
    });
  }

  Future<void> _loadRequests({required bool silent}) async {
    final session = _session;
    if (_activitySession != session) {
      _activitySession = session;
      _outcomes.clear();
      _statusById.clear();
      requests.clear();
    }
    if (!silent) isLoading.value = true;
    try {
      final loaded = await _repository.fetchMyRequests();
      if (isClosed || _session != session) return;
      for (final item in loaded) {
        final previous = _statusById[item.id];
        _statusById[item.id] = item.status;
        if (previous == null || previous == item.status) continue;
        _outcomes.removeWhere((queued) => queued.id == item.id);
        if (JobActivityNotice.fromStatus(item.status) != null) {
          _outcomes.add(item);
        }
      }
      requests.assignAll(loaded);
      hasError.value = false;
      errorMessage.value = '';
    } catch (error) {
      if (!silent && !isClosed && _session == session) {
        hasError.value = true;
        errorMessage.value = AppUtils.sanitizeErrorMessage(error.toString());
      }
    } finally {
      if (!silent && !isClosed) isLoading.value = false;
    }
  }

  Future<void> cancelRequest(int id) async {
    if (isCancelling.value) return;
    isCancelling.value = true;
    try {
      final error = await _repository.cancelRequirement(id);
      if (error == null) {
        AppUtils.showSuccess(AppUtils.tr('job_request_cancelled'));
        await fetchRequests();
      } else {
        AppUtils.showError(error);
      }
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isCancelling.value = false;
    }
  }

  String statusLabelFor(String status) {
    final normalized = status.toLowerCase().trim();
    switch (normalized) {
      case 'applied':
        return AppUtils.tr('status_applied');
      case 'shortlisted':
        return AppUtils.tr('status_shortlisted');
      case 'hired':
        return AppUtils.tr('status_hired');
      case 'rejected':
        return AppUtils.tr('status_rejected');
      case 'reviewed':
        return AppUtils.tr('status_reviewed');
      case 'active':
      case 'pending':
      case 'open':
        return AppUtils.tr('status_active');
      case 'cancelled':
      case 'canceled':
        return AppUtils.tr('status_cancelled');
      case 'fulfilled':
      case 'completed':
      case 'closed':
        return AppUtils.tr('status_fulfilled');
      default:
        return status.replaceAll('_', ' ');
    }
  }
}
