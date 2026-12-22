import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../models/hired_employer_model.dart';
import '../../repositories/hired_employer_repository.dart';

class HiredController extends BaseController {
  static HiredController get to => Get.find();

  final _repo = HiredEmployerRepository();

  final _items = <HiredEmployerModel>[].obs;
  final _currentPage = 1.obs;
  final _hasMore = true.obs;
  final _isLoadingMore = false.obs;
  final _hasLoadedOnce = false.obs;

  List<HiredEmployerModel> get items => _items;
  bool get hasMore => _hasMore.value;
  bool get isLoadingMore => _isLoadingMore.value;
  bool get hasLoadedOnce => _hasLoadedOnce.value;
  bool _refreshing = false;
  bool get isRefreshing => _refreshing;

  Future<void> ensureLoaded() async {
    if (!_hasLoadedOnce.value) {
      await loadHired();
    }
  }

  Future<void> onRefresh() => loadHired(refresh: true, showLoading: false);

  Future<void> loadHired({
    bool refresh = true,
    bool showLoading = true,
  }) async {
    if (refresh) {
      _currentPage.value = 1;
      _hasMore.value = true;
      _refreshing = true;
    }
    if (refresh && (showLoading || _items.isEmpty)) {
      setLoading();
    }
    try {
      final result = await _repo.getHiredEmployers(page: _currentPage.value);
      if (refresh) {
        _items.assignAll(result.data);
      } else {
        _items.addAll(result.data);
      }
      final extraHasMore = result.extra?['has_more'] as bool?;
      _hasMore.value = extraHasMore ?? result.hasNextPage;
      _hasLoadedOnce.value = true;
      _items.isEmpty ? setEmpty() : setSuccess();
    } catch (e) {
      handleException(e);
    } finally {
      if (refresh) _refreshing = false;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore.value || _isLoadingMore.value || _refreshing) return;
    _isLoadingMore.value = true;
    _currentPage.value++;
    await loadHired(refresh: false, showLoading: false);
    _isLoadingMore.value = false;
  }

  void updateItemInList(HiredEmployerModel updated) {
    final idx = _items.indexWhere((r) => r.id == updated.id);
    if (idx != -1) {
      _items[idx] = updated;
    }
  }

  /// Optimistically show a newly hired candidate before/while list reloads.
  void prependOrUpdate(HiredEmployerModel item) {
    if (item.id.isEmpty) return;
    final idx = _items.indexWhere((r) => r.id == item.id);
    if (idx != -1) {
      _items[idx] = item;
    } else {
      _items.insert(0, item);
    }
    _hasLoadedOnce.value = true;
    setSuccess();
  }
}
