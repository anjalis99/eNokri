import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../models/job_model.dart';
import '../../models/job_shortlist_state.dart';
import '../../localization/translation_keys.dart';
import '../../repositories/job_repository.dart';
import '../../widgets/common_dialog.dart';
import '../../utils/form_focus_helper.dart';
import '../dashboard/dashboard_controller.dart';

class JobsController extends BaseController {
  static JobsController get to => Get.find();
  static const draftSubTab = 4;

  JobsController({JobRepository? repository})
      : _repo = repository ?? JobRepository();

  final JobRepository _repo;

  final _jobs = <JobModel>[].obs;
  final _currentPage = 1.obs;
  final _hasMore = true.obs;
  final _selectedStatus = Rxn<String>('active');
  final searchCtrl = TextEditingController();
  final _isLoadingMore = false.obs;
  final activeCount = 0.obs;
  final inactiveCount = 0.obs;

  /// My Jobs opens this sub-tab once, such as after saving a job.
  int? pendingJobsSubTab;
  final subTabJumpToken = 0.obs;
  bool resetSearchOnSubTabJump = false;

  void openJobsSubTab(int tab, {bool resetSearch = false}) {
    pendingJobsSubTab = tab;
    resetSearchOnSubTabJump = resetSearch;
    subTabJumpToken.value++;
  }

  // For create/edit
  final titleCtrl = TextEditingController();
  final categoryCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();
  final experienceCtrl = TextEditingController();
  final locationCtrl = TextEditingController();
  final salaryMinCtrl = TextEditingController();
  final salaryMaxCtrl = TextEditingController();
  final openingsCtrl = TextEditingController(text: '1');
  final createFormKey = GlobalKey<FormState>();

  final _selectedJobType = 'Full-time'.obs;
  final _selectedQualification = Rxn<String>();
  final _selectedSkills = <String>[].obs;
  final _editingJob = Rxn<JobModel>();

  JobShortlistState? get shortlists => Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>().shortlists
      : null;

  List<JobModel> get jobs => _jobs;
  bool get hasMore => _hasMore.value;
  bool get isLoadingMore => _isLoadingMore.value;
  bool _refreshing = false;
  int _listRequest = 0;
  bool get isRefreshing => _refreshing;
  String? get selectedStatus => _selectedStatus.value;
  String get selectedJobType => _selectedJobType.value;
  String? get selectedQualification => _selectedQualification.value;
  List<String> get selectedSkills => _selectedSkills;
  JobModel? get editingJob => _editingJob.value;

  @override
  void onInit() {
    super.onInit();
    loadJobs();
    // Debounced search
    debounce(
      searchCtrl.obs,
      (_) => loadJobs(),
      time: const Duration(milliseconds: 500),
    );
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    titleCtrl.dispose();
    categoryCtrl.dispose();
    descriptionCtrl.dispose();
    experienceCtrl.dispose();
    locationCtrl.dispose();
    salaryMinCtrl.dispose();
    salaryMaxCtrl.dispose();
    openingsCtrl.dispose();
    super.onClose();
  }

  void setStatus(String? status) {
    // My Jobs opens with the same Active tab the first fetch already uses.
    // Reloading again would keep the list on the shimmer until a second call.
    if (_selectedStatus.value == status && (_refreshing || _jobs.isNotEmpty)) {
      return;
    }
    final changed = _selectedStatus.value != status;
    _selectedStatus.value = status;
    if (changed) _jobs.clear();
    loadJobs(showLoading: _jobs.isEmpty);
  }

  void showSavedJob({
    required String status,
    JobModel? createdJob,
    String? savedJobId,
  }) {
    final (tab, index) = switch (status) {
      'draft' => ('draft', draftSubTab),
      'active' => ('active', 0),
      _ => ('inactive', 1),
    };
    searchCtrl.clear();
    if (_selectedStatus.value != tab) _jobs.clear();
    _selectedStatus.value = tab;
    if (createdJob != null && _belongsToTab(createdJob, tab)) {
      _jobs.removeWhere((job) => job.id == createdJob.id);
      _jobs.insert(0, createdJob);
      _updateVisibleCount(tab);
      setSuccess();
    }
    loadJobs(afterSave: true, createdJob: createdJob, savedJobId: savedJobId);
    openJobsSubTab(index, resetSearch: true);
  }

  bool _belongsToTab(JobModel job, String? tab) => switch (tab) {
    'active' => job.postingStatus == 'active',
    'draft' => job.isDraft && !job.isPermanentlyClosed,
    'inactive' => !job.isDraft && job.postingStatus != 'active',
    _ => true,
  };

  void _updateVisibleCount(String? tab) {
    final count = switch (tab) {
      'active' => activeCount,
      'inactive' => inactiveCount,
      _ => null,
    };
    if (count != null && count.value < _jobs.length) {
      count.value = _jobs.length;
    }
  }

  void setJobType(String type) => _selectedJobType.value = type;
  void setQualification(String? q) => _selectedQualification.value = q;

  void addSkill(String skill) {
    if (!_selectedSkills.contains(skill)) {
      _selectedSkills.add(skill);
    }
  }

  void removeSkill(String skill) => _selectedSkills.remove(skill);

  Future<void> loadJobs({
    bool refresh = true,
    bool showLoading = true,
    bool afterSave = false,
    JobModel? createdJob,
    String? savedJobId,
  }) async {
    final request = refresh ? ++_listRequest : _listRequest;
    final page = refresh ? 1 : _currentPage.value + 1;
    final tab = _selectedStatus.value;
    final search = searchCtrl.text.trim();
    if (refresh) {
      _refreshing = true;
      _isLoadingMore.value = false;
      if (showLoading && _jobs.isEmpty) setLoading();
    }
    final expectedId = createdJob?.id ?? savedJobId;
    bool matchesSavedJob(JobModel job) =>
        job.id == expectedId && _belongsToTab(job, tab);
    bool isCurrent() => !isClosed && request == _listRequest;
    try {
      var result = await _repo.getJobs(page: page, tab: tab, search: search);
      if (!isCurrent()) return;
      if (afterSave &&
          result.success &&
          (expectedId == null
              ? result.data.isEmpty
              : !result.data.any(matchesSavedJob))) {
        // The list endpoint can lag behind the save response.
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!isCurrent()) return;
        result = await _repo.getJobs(page: page, tab: tab, search: search);
        if (!isCurrent()) return;
      }
      if (!result.success) {
        if (_jobs.isEmpty) setError(result.message);
        return;
      }
      final jobs = result.data.where((job) => _belongsToTab(job, tab)).toList();
      if (createdJob != null && _belongsToTab(createdJob, tab)) {
        final index = jobs.indexWhere((job) => job.id == createdJob.id);
        final listedJob = index >= 0 ? jobs.removeAt(index) : null;
        jobs.insert(
          0,
          listedJob != null && matchesSavedJob(listedJob) ? listedJob : createdJob,
        );
      }
      if (refresh) {
        _jobs.assignAll(jobs);
      } else {
        _jobs.addAll(jobs);
      }
      _currentPage.value = page;
      _hasMore.value = result.hasNextPage;
      final active = JobModel.toInt(result.extra?['active']);
      final inactive = JobModel.toInt(result.extra?['inactive']);
      if (active != null) activeCount.value = active;
      if (inactive != null) inactiveCount.value = inactive;
      _updateVisibleCount(tab);
      _jobs.isEmpty ? setEmpty() : setSuccess();
    } catch (e) {
      if (!isCurrent()) return;
      handleException(e);
      if (createdJob != null && _jobs.isNotEmpty) setSuccess();
    } finally {
      if (isCurrent()) {
        if (refresh) {
          _refreshing = false;
        } else {
          _isLoadingMore.value = false;
        }
      }
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore.value || _isLoadingMore.value || _refreshing || isLoading) {
      return;
    }
    _isLoadingMore.value = true;
    await loadJobs(refresh: false);
  }

  Future<void> createJob() async {
    if (!FormFocusHelper.validateAndFocus(createFormKey)) return;
    setLoading();
    try {
      final data = _buildJobPayload();
      final result = _editingJob.value != null
          ? await _repo.updateJob(_editingJob.value!.id, data)
          : await _repo.createJob(data);

      setSuccess();
      if (result.success) {
        showSuccess(_editingJob.value != null
            ? 'Job updated successfully!'
            : 'Job posted successfully!');
        await loadJobs();
        Get.back();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Map<String, dynamic> _buildJobPayload() => {
        'title': titleCtrl.text.trim(),
        'category': categoryCtrl.text.trim(),
        'description': descriptionCtrl.text.trim(),
        'skills': _selectedSkills.toList(),
        'qualification': _selectedQualification.value,
        'experience': experienceCtrl.text.trim(),
        'salary_min': int.tryParse(salaryMinCtrl.text.trim()),
        'salary_max': int.tryParse(salaryMaxCtrl.text.trim()),
        'location': locationCtrl.text.trim(),
        'job_type': _selectedJobType.value,
        'openings': int.tryParse(openingsCtrl.text.trim()) ?? 1,
      };

  void populateForEdit(JobModel job) {
    _editingJob.value = job;
    titleCtrl.text = job.title;
    categoryCtrl.text = job.category ?? '';
    descriptionCtrl.text = job.description ?? '';
    experienceCtrl.text = job.experience ?? '';
    locationCtrl.text = job.location ?? '';
    salaryMinCtrl.text = job.salaryMin?.toString() ?? '';
    salaryMaxCtrl.text = job.salaryMax?.toString() ?? '';
    openingsCtrl.text = job.openings.toString();
    _selectedJobType.value = job.jobType;
    _selectedQualification.value = job.qualification;
    _selectedSkills.assignAll(job.skills);
  }

  void clearCreateForm() {
    _editingJob.value = null;
    titleCtrl.clear();
    categoryCtrl.clear();
    descriptionCtrl.clear();
    experienceCtrl.clear();
    locationCtrl.clear();
    salaryMinCtrl.clear();
    salaryMaxCtrl.clear();
    openingsCtrl.text = '1';
    _selectedJobType.value = 'Full-time';
    _selectedQualification.value = null;
    _selectedSkills.clear();
  }

  final _draftActivations = <String>{};

  Future<void> _activateDraft(String jobId) async {
    if (!_draftActivations.add(jobId)) return;
    try {
      final result = await _repo.activateDraft(jobId);
      if (isClosed) return;
      final saved = result.data;
      if (!result.success) {
        showError(result.message);
      } else if (saved?.postingStatus != 'active') {
        showError(JobModel.postingStatusError('active', saved?.postingStatus));
      } else {
        showSavedJob(status: 'active', createdJob: saved);
        showSuccess(TKeys.jobMarkedActive.tr);
        if (Get.isRegistered<DashboardController>()) {
          await Get.find<DashboardController>().loadDashboard(showLoading: false);
        }
      }
    } catch (e) {
      if (!isClosed) handleException(e);
    } finally {
      _draftActivations.remove(jobId);
    }
  }

  Future<void> changeStatus(String jobId, bool makeActive) async {
    final idx = _jobs.indexWhere((job) => job.id == jobId);
    if (idx != -1) {
      final job = _jobs[idx];
      if (job.isDraft && !job.isPermanentlyClosed) {
        if (makeActive) await _activateDraft(jobId);
        return;
      }
      if (!job.canToggleActiveStatus) return;
    }

    // Optimistic update — remove from current tab immediately
    final currentTab = _selectedStatus.value; // 'active', 'inactive', or null
    if (makeActive && currentTab == 'inactive') {
      // Moving to active tab: remove from inactive list
      _jobs.removeWhere((j) => j.id == jobId);
      inactiveCount.value = (inactiveCount.value - 1).clamp(0, 99999);
      activeCount.value++;
    } else if (!makeActive && currentTab == 'active') {
      // Moving to inactive tab: remove from active list
      _jobs.removeWhere((j) => j.id == jobId);
      activeCount.value = (activeCount.value - 1).clamp(0, 99999);
      inactiveCount.value++;
    }
    if (_jobs.isEmpty) setEmpty();
    try {
      final result = await _repo.toggleJobStatus(jobId, makeActive);
      if (result.success) {
        showSuccess(result.message.isNotEmpty
            ? result.message
            : makeActive ? 'Job marked as active.' : 'Job marked as inactive.');
        // Sync Home screen if it's alive
        if (Get.isRegistered<DashboardController>()) {
          Get.find<DashboardController>().syncJobStatus(jobId, makeActive);
        }
        // Refresh to sync counts and any server-side changes
        await loadJobs();
      } else {
        showError(result.message);
        await loadJobs(); // revert optimistic change
      }
    } catch (e) {
      handleException(e);
      await loadJobs(); // revert optimistic change
    }
  }

  Future<void> deleteJob(String jobId) async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.deleteJob.tr,
      message: TKeys.deleteJobDialogMessage.tr,
      confirmLabel: TKeys.deleteAction.tr,
      isDestructive: true,
    );
    if (confirmed != true) return;
    try {
      final result = await _repo.deleteJob(jobId);
      if (result.success) {
        showSuccess(TKeys.jobDeletedSuccess.tr);
        await loadJobs();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> duplicateJob(String jobId) async {
    try {
      final result = await _repo.duplicateJobById(jobId);
      if (result.success) {
        showSuccess(TKeys.jobDuplicatedSuccess.tr);
        await loadJobs();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }
}
