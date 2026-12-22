import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/candidate_model.dart';
import '../../repositories/candidate_repository.dart';

class CandidatesController extends BaseController {
  static CandidatesController get to => Get.find();

  final _repo = CandidateRepository();

  final _candidates = <CandidateModel>[].obs;
  final _bookmarkOverrides = <String, bool>{}.obs;
  final _updatingBookmarks = <String>{}.obs;

  bool isBookmarkSaved(CandidateModel candidate) =>
      _bookmarkOverrides[candidate.id] ?? candidate.isSaved;

  bool isBookmarkBusy(CandidateModel candidate) =>
      _updatingBookmarks.contains(candidate.id);
  final _currentPage = 1.obs;
  final _hasMore = true.obs;
  final _isLoadingMore = false.obs;
  final _selectedStatus = Rxn<String>();
  final _selectedJobId = Rxn<String>();
  final searchCtrl = TextEditingController();

  List<CandidateModel> get candidates => _candidates;
  bool get hasMore => _hasMore.value;
  bool get isLoadingMore => _isLoadingMore.value;
  String? get selectedStatus => _selectedStatus.value;

  void setJobFilter(String? jobId) {
    _selectedJobId.value = jobId;
    loadCandidates();
  }

  @override
  void onInit() {
    super.onInit();
    loadCandidates();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }

  void setStatus(String? status) {
    _selectedStatus.value = status;
    loadCandidates();
  }

  Future<void> loadCandidates({bool refresh = true}) async {
    if (refresh) {
      _currentPage.value = 1;
      _hasMore.value = true;
    }
    if (refresh) setLoading();
    try {
      final result = await _repo.getCandidates(
        jobId: _selectedJobId.value ?? '',
        page: _currentPage.value,
        status: _selectedStatus.value,
        search: searchCtrl.text.trim(),
      );
      if (refresh) {
        _candidates.assignAll(result.data);
      } else {
        _candidates.addAll(result.data);
      }
      _hasMore.value = result.hasNextPage;
      result.data.isEmpty ? setEmpty() : setSuccess();
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore.value || _isLoadingMore.value || isLoading) return;
    _isLoadingMore.value = true;
    _currentPage.value++;
    try {
      await loadCandidates(refresh: false);
    } finally {
      _isLoadingMore.value = false;
    }
  }

  Future<void> updateStatus(String candidateId, String status) async {
    try {
      final result = await _repo.updateCandidateStatus(candidateId, status);
      if (result.success) {
        final idx = _candidates.indexWhere((c) => c.id == candidateId);
        if (idx != -1) {
          _candidates[idx] = _candidates[idx].copyWith(status: status);
        }
        showSuccess('Status updated to $status');
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> toggleBookmark(CandidateModel candidate) async {
    if (isClosed || !_updatingBookmarks.add(candidate.id)) return;
    final saving = !isBookmarkSaved(candidate);
    try {
      var userId = candidate.userId;
      if (!saving && userId.isEmpty) {
        final detail = await _repo.getCandidateDetail(candidate.id);
        userId = detail.data?.userId ?? '';
        if (isClosed) return;
        if (!detail.success || userId.isEmpty) {
          showError(TKeys.somethingWentWrong.tr);
          return;
        }
      }

      final result = userId.isEmpty
          ? await _repo.saveCandidate(candidate.id)
          : saving
              ? await _repo.saveApplicationCandidate(userId)
              : await _repo.unsaveApplicationCandidate(userId);
      if (isClosed) return;
      if (result.success) {
        _bookmarkOverrides[candidate.id] = saving;
        showSuccess((saving ? TKeys.candidateSaved : TKeys.candidateUnsaved).tr);
      } else {
        showError(result.message);
      }
    } catch (e) {
      if (!isClosed) handleException(e);
    } finally {
      if (!isClosed) _updatingBookmarks.remove(candidate.id);
    }
  }
}
