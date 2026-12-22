import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../models/user_requirement_model.dart';
import '../../repositories/user_requirement_repository.dart';
import '../../storage/app_preferences.dart';

class JobRequestsController extends BaseController {
  static JobRequestsController get to => Get.find();

  final _repo = UserRequirementRepository();

  final _requests = <UserRequirementModel>[].obs;
  final _currentPage = 1.obs;
  final _hasMore = true.obs;
  final _isLoadingMore = false.obs;
  final _selectedCityId = Rxn<int>();
  final _selectedCategoryId = Rxn<int>();
  final _hasLoadedOnce = false.obs;

  List<UserRequirementModel> get requests => _requests;
  bool get hasMore => _hasMore.value;
  bool get isLoadingMore => _isLoadingMore.value;
  int? get selectedCityId => _selectedCityId.value;
  int? get selectedCategoryId => _selectedCategoryId.value;
  bool get hasLoadedOnce => _hasLoadedOnce.value;
  bool _refreshing = false;
  bool get isRefreshing => _refreshing;

  Future<void> ensureLoaded() async {
    if (!_hasLoadedOnce.value) {
      await loadRequests();
    }
  }

  void setCityFilter(int? cityId) {
    _selectedCityId.value = cityId;
    loadRequests();
  }

  void setCategoryFilter(int? categoryId) {
    _selectedCategoryId.value = categoryId;
    loadRequests();
  }

  Future<void> onRefresh() =>
      loadRequests(refresh: true, showLoading: false);

  Future<void> loadRequests({
    bool refresh = true,
    bool showLoading = true,
  }) async {
    if (refresh) {
      _currentPage.value = 1;
      _hasMore.value = true;
      _refreshing = true;
    }
    if (refresh && (showLoading || _requests.isEmpty)) {
      setLoading();
    }
    try {
      final result = await _repo.getUserRequirements(
        cityId: _selectedCityId.value,
        categoryId: _selectedCategoryId.value,
        page: _currentPage.value,
      );
      if (refresh) {
        final previous = {for (final r in _requests) r.id: r};
        _requests.assignAll(
          result.data.map((item) {
            final prev = previous[item.id];
            return prev != null ? prev.mergeWith(item) : item;
          }),
        );
      } else {
        _requests.addAll(result.data);
      }
      _cacheHiredFromList(result.data);
      final extraHasMore = result.extra?['has_more'] as bool?;
      _hasMore.value = extraHasMore ?? result.hasNextPage;
      _hasLoadedOnce.value = true;
      _requests.isEmpty ? setEmpty() : setSuccess();
    } catch (e) {
      handleException(e);
    } finally {
      if (refresh) _refreshing = false;
    }
  }

  void _cacheHiredFromList(List<UserRequirementModel> items) {
    for (final item in items) {
      if (item.id.isEmpty) continue;
      if (item.normalizedStatus != 'hired' &&
          !UserRequirementModel.hasHireMarker(item.raw)) {
        continue;
      }
      AppPreferences.saveHiredStaffItem({
        ...item.raw,
        'id': item.id,
        'status': 'hired',
        'status_label': 'Hired',
        'full_name': item.userName,
        'user_name': item.userName,
        'category': item.category,
        'job_details': item.jobDetails,
        'description': item.jobDetails,
        'hired_at': item.raw['hired_at'] ?? DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore.value || _isLoadingMore.value || _refreshing) return;
    _isLoadingMore.value = true;
    _currentPage.value++;
    await loadRequests(refresh: false, showLoading: false);
    _isLoadingMore.value = false;
  }

  void updateRequestInList(UserRequirementModel updated) {
    final idx = _requests.indexWhere((r) => r.id == updated.id);
    if (idx != -1) {
      _requests[idx] = updated;
    }
  }
}
