import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../shared/rejection_reason.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/home_job_activity.dart';
import '../../models/job_model.dart';
import '../../models/job_shortlist_state.dart';
import '../../repositories/candidate_repository.dart';
import '../../repositories/job_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/candidate_availability.dart';
import '../../utils/candidate_premium.dart';
import '../../utils/helpers.dart';
import '../../widgets/common_dialog.dart';
import '../dashboard/dashboard_controller.dart';
import '../jobs/jobs_controller.dart';

class JobDetailsController extends BaseController {
  JobDetailsController({JobRepository? jobRepository})
      : _jobRepo = jobRepository ?? JobRepository();

  final JobRepository _jobRepo;
  final _candidateRepo = CandidateRepository();

  final jobData = Rxn<Map<String, dynamic>>();
  final candidates = RxList<Map<String, dynamic>>([]);
  final _confirmedRejectionReasons = <String, String>{}.obs;

  void rememberRejectionReason(String applicationId, String reason) {
    if (applicationId.isNotEmpty && reason.isNotEmpty) {
      _confirmedRejectionReasons[applicationId] = reason;
    }
  }

  String? candidateRejectionReason(Map<String, dynamic> candidate) {
    final id = (candidate['application_id'] ?? candidate['id'] ?? '').toString();
    return rejectionReasonFromJson(candidate, allowGenericReason: true) ??
        _confirmedRejectionReasons[id];
  }
  final selectedTab = 'applied'.obs;
  final candidateTabs = RxList<Map<String, dynamic>>([]);
  final candidateCounts = Rxn<Map<String, dynamic>>();
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  final isDescExpanded = false.obs;
  final premiumFirst = false.obs;

  /// [candidates] with Premium ones first when [premiumFirst] is on (stable).
  List<Map<String, dynamic>> get visibleCandidates {
    final list = candidates.toList();
    if (!premiumFirst.value) return list;
    final premium = list.where(CandidatePremium.isPremium).toList();
    final others = list.where((c) => !CandidatePremium.isPremium(c)).toList();
    return [...premium, ...others];
  }

  void togglePremiumFirst() => premiumFirst.toggle();

  int _currentPage = 1;
  int _detailsRequest = 0;
  late final String jobId;
  late final JobShortlistState shortlists =
      Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>().shortlists
      : JobShortlistState();

  Future<void> duplicateJob() async {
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
        showSuccess(
          result.message.isNotEmpty
              ? result.message
              : TKeys.jobDuplicatedSuccessLong.tr,
        );
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  @override
  void onInit() {
    super.onInit();
    final arguments = Get.arguments;
    jobId = (arguments is Map ? arguments['jobId'] ?? '' : arguments ?? '')
        .toString();
    final tab = arguments is Map ? arguments['candidateTab'] : null;
    if (tab is String && _visibleTabOrder.contains(tab)) selectedTab.value = tab;
    final preview = arguments is Map ? arguments['preview'] : null;
    if (preview is Map) {
      jobData.value = JobModel.normalizeJobMap(
        Map<String, dynamic>.from(preview),
      );
    }
    loadJobDetails();
  }

  Future<void> loadJobDetails({bool isTabSwitch = false}) async {
    final request = ++_detailsRequest;
    final tab = selectedTab.value;
    _currentPage = 1;
    hasMore.value = false;
    if (!isTabSwitch) setLoading();
    try {
      final res = await _jobRepo.getJobDetails(
        jobId,
        candidateTab: tab,
        page: 1,
      );
      if (isClosed || request != _detailsRequest) return;
      setSuccess();
      if (res.success && res.data != null) {
        final rows = _parseResponse(res.data!, tab);
        if (tab == 'shortlisted') {
          await _mergeLegacyUnderReview(rows, request);
        }
      }
    } catch (e) {
      if (!isClosed && request == _detailsRequest) handleException(e);
    }
  }

  static const _visibleTabOrder = [
    'applied',
    'shortlisted',
    'hired',
    'rejected',
  ];

  List<Map<String, dynamic>> _parseResponse(
    Map<String, dynamic> data,
    String tab,
  ) {
    final counts = data['candidate_counts'] as Map<String, dynamic>?;
    candidateCounts.value = counts;
    final rawJob = data['job'];
    final job = rawJob is Map ? Map<String, dynamic>.from(rawJob) : null;
    if (job != null && counts != null) job['candidate_counts'] = counts;

    final tabs = _normalizeCandidateTabs(
      data['candidate_tabs'] as List<dynamic>? ?? const [],
      counts,
    );
    final shortlistedTab = tabs.firstWhere((entry) => entry['key'] == 'shortlisted');
    final apiCount = JobModel.shortlistedCountFromDetail(data);
    final rows = _candidateRows(data, tab);
    final serverCount = [
      apiCount,
      shortlistedTab['count'] as int,
      _shortlistedRowCount(rows),
    ].reduce((a, b) => a > b ? a : b);

    if (tab == 'applied') shortlists.rememberShortlisted(jobId, rows);
    final merged = shortlists.mergeCandidates(jobId, rows, tab: tab);
    shortlists.observeCount(jobId, serverCount, minimum: tab != 'shortlisted');
    shortlistedTab['count'] = shortlists.countFor(jobId, serverCount);
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().observeHomeHiredCount(
        jobId,
        JobModel.hiredCountFromDetail(data),
        title: job?['title']?.toString(),
      );
    }
    candidateTabs.assignAll(tabs);
    final keepDraft = job != null &&
        job['status'] == null &&
        job['job_state'] == null &&
        JobModel.isDraftFromMap(jobData.value ?? {});
    jobData.value = job == null ? null : JobModel.normalizeJobMap({
      ...job,
      if (keepDraft) ...{'status': 'draft', 'is_active': false},
      'shortlisted_count': shortlistedTab['count'],
    });
    candidates.assignAll(merged);
    final cands = data['candidates'] as Map<String, dynamic>? ?? {};
    final pag = cands['pagination'] as Map<String, dynamic>? ?? {};
    hasMore.value = pag['has_more'] as bool? ?? false;
    return rows;
  }

  List<Map<String, dynamic>> _candidateRows(
    Map<String, dynamic> data,
    String tab,
  ) {
    final cands = data['candidates'] as Map<String, dynamic>? ?? {};
    return (cands['items'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((row) => _tagCandidateForTab(row, tab))
        .toList();
  }

  Map<String, dynamic> _tagCandidateForTab(Map raw, String tab) {
    final map = CandidateAvailability.stripContact(raw);
    map['candidate_tab'] = tab;
    final status = Helpers.resolveCandidateStatus(map, tab: tab);
    if (status == 'shortlisted') return JobShortlistState.asShortlisted(map);
    if (status == 'hired' || status == 'rejected') {
      map['status'] = status;
      map['application_status'] = status;
      map['status_tab'] = status;
      map['is_shortlisted'] = false;
      final action = map['employer_action'];
      map['employer_action'] = {
        if (action is Map) ...action,
        'status': status,
      };
      if ((map['status_label']?.toString() ?? '').trim().isEmpty) {
        map['status_label'] = Helpers.statusLabel(status);
      }
    }
    return map;
  }

  List<Map<String, dynamic>> _normalizeCandidateTabs(
    List<dynamic> raw,
    Map<String, dynamic>? counts,
  ) {
    final tabCounts = <String, int>{};
    for (final item in raw.whereType<Map>()) {
      final key = item['key']?.toString() ?? '';
      final count = JobModel.toInt(item['count']);
      if (count != null) tabCounts[key] = count;
    }

    final underReview = JobModel.toInt(counts?['under_review']) ??
        JobModel.toInt(counts?['review']) ??
        tabCounts['under_review'] ??
        tabCounts['review'] ??
        0;
    return _visibleTabOrder.map((key) {
      final count = tabCounts[key] ?? JobModel.toInt(counts?[key]) ?? 0;
      return <String, dynamic>{
        'key': key,
        'label': Helpers.statusLabel(key),
        'count': key == 'shortlisted' ? count + underReview : count,
      };
    }).toList();
  }

  /// Older applications stored as under_review belong in the Shortlisted tab.
  Future<void> _mergeLegacyUnderReview(
    List<Map<String, dynamic>> shortlistRows,
    int request,
  ) async {
    try {
      final result = await _jobRepo.getJobDetails(
        jobId,
        candidateTab: 'under_review',
        page: 1,
      );
      if (isClosed || request != _detailsRequest || !result.success || result.data == null) {
        return;
      }
      final legacyRows = _candidateRows(result.data!, 'under_review');
      if (legacyRows.isEmpty) return;

      final rows = [...shortlistRows, ...legacyRows];
      candidates.assignAll(
        shortlists.mergeCandidates(jobId, rows, tab: 'shortlisted'),
      );
      shortlists.observeCount(jobId, _shortlistedRowCount(rows), minimum: true);
      _updateShortlistedCount();
    } catch (_) {}
  }

  int _shortlistedRowCount(List<Map<String, dynamic>> rows) {
    final ids = <String>{};
    return rows.where((row) {
      if (Helpers.resolveCandidateStatus(row) != 'shortlisted') return false;
      final id = JobShortlistState.applicationId(row);
      return id.isEmpty || ids.add(id);
    }).length;
  }

  void switchTab(String tabKey) {
    if (selectedTab.value == tabKey) return;
    selectedTab.value = tabKey;
    candidates.assignAll(
      shortlists.mergeCandidates(jobId, const [], tab: tabKey),
    );
    loadJobDetails(isTabSwitch: true);
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !hasMore.value) return;
    final request = _detailsRequest;
    final tab = selectedTab.value;
    final page = _currentPage + 1;
    isLoadingMore.value = true;
    try {
      final res = await _jobRepo.getJobDetails(
        jobId,
        candidateTab: tab,
        page: page,
      );
      if (isClosed || request != _detailsRequest || !res.success || res.data == null) {
        return;
      }

      candidates.assignAll(shortlists.mergeCandidates(
        jobId,
        [...candidates, ..._candidateRows(res.data!, tab)],
        tab: tab,
      ));
      _currentPage = page;
      final cands = res.data!['candidates'] as Map<String, dynamic>? ?? {};
      final pag = cands['pagination'] as Map<String, dynamic>? ?? {};
      hasMore.value = pag['has_more'] as bool? ?? false;
    } catch (_) {
      // Keep the current page so scrolling can retry.
    } finally {
      isLoadingMore.value = false;
    }
  }

  bool _activatingDraft = false;

  Future<void> _activateDraft(Map<String, dynamic> current) async {
    if (_activatingDraft) return;
    _activatingDraft = true;
    try {
      final result = await _jobRepo.activateDraft(jobId);
      if (isClosed) return;
      final saved = result.data;
      if (!result.success) {
        showError(result.message);
      } else if (saved?.postingStatus != 'active') {
        showError(JobModel.postingStatusError('active', saved?.postingStatus));
      } else {
        jobData.value = JobModel.normalizeJobMap({
          ...current,
          'status': 'active',
          'job_state': 'active',
          'is_active': true,
          'status_label': TKeys.jobActive.tr,
          'job_state_label': TKeys.jobActive.tr,
          'inactive_reason': null,
        });
        showSuccess(TKeys.jobMarkedActive.tr);
        await _refreshEmployerJobLists();
      }
    } catch (e) {
      if (!isClosed) handleException(e);
    } finally {
      _activatingDraft = false;
    }
  }

  Future<void> toggleStatus() async {
    final current = jobData.value ?? {};
    if (JobModel.isPermanentlyClosedFromMap(current)) return;
    if (JobModel.isDraftFromMap(current)) {
      await _activateDraft(current);
      return;
    }
    final currentlyActive = JobModel.isActiveFromMap(current);
    final newActive = !currentlyActive;
    try {
      final result = await _jobRepo.toggleJobStatus(jobId, newActive);
      if (result.success) {
        // Update local jobData immediately so UI reacts without full reload
        if (result.data != null) {
          jobData.value = JobModel.normalizeJobMap(
            Map<String, dynamic>.from(result.data!),
          );
        } else {
          final updated = Map<String, dynamic>.from(current);
          updated['is_active'] = newActive;
          updated['job_state'] = newActive ? 'active' : 'inactive';
          updated['job_state_label'] =
              newActive ? TKeys.jobActive.tr : TKeys.jobInactive.tr;
          updated['inactive_reason'] = newActive ? null : 'manually_closed';
          updated['is_vacancies_filled'] = false;
          updated['status'] = newActive ? 'published' : 'closed';
          updated['status_label'] =
              newActive ? TKeys.jobActive.tr : TKeys.jobInactive.tr;
          jobData.value = JobModel.normalizeJobMap(updated);
        }
        showSuccess(
          result.message.isNotEmpty
              ? result.message
              : newActive
              ? TKeys.jobMarkedActive.tr
              : TKeys.jobMarkedInactive.tr,
        );
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> underReviewCandidate(Map<String, dynamic> candidate) async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.underReviewDialogTitle.tr,
      message: TKeys.underReviewDialogMessage.tr,
      confirmLabel: TKeys.underReview.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final appId =
          (candidate['application_id'] ?? candidate['id'] ?? '').toString();
      final res = await _candidateRepo.updateApplicationStatus(
        jobId: jobId,
        applicationId: appId,
        action: 'review',
      );
      if (res.success) {
        showSuccess(
          res.message.isNotEmpty
              ? res.message
              : TKeys.candidateMovedUnderReview.tr,
        );
        loadJobDetails(isTabSwitch: true);
      } else {
        showError(res.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> hireCandidate(Map<String, dynamic> candidate) async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.hireDialogTitle.tr,
      message: TKeys.hireDialogMessage.tr,
      confirmLabel: TKeys.hire.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final appId =
          (candidate['application_id'] ?? candidate['id'] ?? '').toString();
      final countBeforeHire = Get.isRegistered<DashboardController>()
          ? Get.find<DashboardController>().homeActivityCount(
              jobId,
              JobActivityStage.hired,
            )
          : null;
      final res = await _candidateRepo.updateApplicationStatus(
        jobId: jobId,
        applicationId: appId,
        action: 'hire',
      );
      if (res.success) {
        showSuccess(TKeys.candidateHiredSuccess.tr);
        _recordHomeActivity(
          appId,
          JobActivityStage.hired,
          countBeforeAction: countBeforeHire,
        );
        shortlists.remove(jobId, appId);
        selectedTab.value = 'hired';
        await loadJobDetails(isTabSwitch: true);
        await _refreshEmployerJobLists();
      } else {
        showError(res.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> shortlistCandidate(Map<String, dynamic> candidate) async {
    // Step 1: confirmation dialog
    final confirmed = await AppCommonDialog.show(
      title: TKeys.shortlistDialogTitle.tr,
      message: TKeys.shortlistDialogMessage.tr,
      confirmLabel: TKeys.shortlist.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;

    // Step 2: call API
    try {
      final appId =
          (candidate['application_id'] ?? candidate['id'] ?? '').toString();
      final res = await _candidateRepo.updateApplicationStatus(
        jobId: jobId,
        applicationId: appId,
        action: 'shortlist',
      );
      if (res.success) {
        showSuccess(TKeys.candidateShortlisted.tr);
        recordShortlist(appId, candidate);
        await loadJobDetails(isTabSwitch: true);
        await _refreshEmployerJobLists();
      } else {
        showError(res.message ?? TKeys.failedToShortlist.tr);
      }
    } catch (e) {
      handleException(e);
    }
  }

  void recordShortlist(String appId, Map<String, dynamic> candidate) {
    _recordHomeActivity(appId, JobActivityStage.shortlisted);
    final dashboardCount = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>().shortlistedCountFor(jobId)
        : 0;
    shortlists.confirm(jobId, appId, candidate, currentCount: dashboardCount);
    final rows = selectedTab.value == 'shortlisted'
        ? candidates.toList()
        : const <Map<String, dynamic>>[];
    selectedTab.value = 'shortlisted';
    candidates.assignAll(
      shortlists.mergeCandidates(jobId, rows, tab: 'shortlisted'),
    );
    _updateShortlistedCount();
  }

  void _recordHomeActivity(
    String appId,
    JobActivityStage stage, {
    int? countBeforeAction,
  }) {
    if (!Get.isRegistered<DashboardController>()) return;
    Get.find<DashboardController>().recordJobActivity(
      jobId,
      appId,
      stage,
      jobTitle: jobData.value?['title']?.toString() ?? '',
      countBeforeAction: countBeforeAction,
    );
  }

  void _updateShortlistedCount() {
    final count = shortlists.countFor(jobId, 0);
    final index = candidateTabs.indexWhere((tab) => tab['key'] == 'shortlisted');
    if (index >= 0) {
      candidateTabs[index] = {...candidateTabs[index], 'count': count};
    }
    final job = jobData.value;
    if (job != null) jobData.value = {...job, 'shortlisted_count': count};
  }

  Future<void> rejectCandidate(Map<String, dynamic> candidate) async {
    // Step 1: confirmation dialog
    final confirmed = await AppCommonDialog.show(
      title: TKeys.rejectDialogTitle.tr,
      message: TKeys.rejectDialogMessage.tr,
      confirmLabel: TKeys.reject.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;

    // Step 2: reason bottom sheet
    final reason = await _showRejectReasonSheet();
    if (reason == null) return; // dismissed

    // Step 3: call API
    try {
      final appId =
          (candidate['application_id'] ?? candidate['id'] ?? '').toString();
      final res = await _candidateRepo.updateApplicationStatus(
        jobId: jobId,
        applicationId: appId,
        action: 'reject',
        reason: reason,
      );
      if (res.success) {
        rememberRejectionReason(appId, reason);
        showSuccess(TKeys.candidateRejected.tr);
        shortlists.remove(jobId, appId);
        await loadJobDetails(isTabSwitch: true);
        await _refreshEmployerJobLists();
      } else {
        showError(res.message ?? TKeys.failedToReject.tr);
      }
    } catch (e) {
      handleException(e);
    }
  }

  /// Shows a bottom sheet with a "Reason For Rejecting" text field.
  /// Returns the entered reason string, or null if dismissed without submitting.
  Future<String?> _showRejectReasonSheet() async {
    final reasonCtrl = TextEditingController();
    final context = Get.context;
    if (context == null) return null;

    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _RejectReasonSheet(
        reasonCtrl: reasonCtrl,
        onReject: () {
          Navigator.of(sheetContext).pop(reasonCtrl.text.trim());
        },
        onDismiss: () => Navigator.of(sheetContext).pop(null),
      ),
    );
  }

  Future<void> _refreshEmployerJobLists() async {
    if (Get.isRegistered<JobsController>()) {
      await Get.find<JobsController>()
          .loadJobs(refresh: true, showLoading: false);
    }
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().loadDashboard(showLoading: false);
    }
  }
}

// ─────────────────────────── Reject Reason Bottom Sheet ──────────────────────

class _RejectReasonSheet extends StatelessWidget {
  final TextEditingController reasonCtrl;
  final VoidCallback onReject;
  final VoidCallback onDismiss;

  const _RejectReasonSheet({
    required this.reasonCtrl,
    required this.onReject,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final viewInsets = mediaQuery.viewInsets;
    final keyboardOpen = viewInsets.bottom > 0;
    final sectionGap = keyboardOpen ? 12.h : 20.h;
    final bottomPad = keyboardOpen
        ? 12.h
        : 24.h + mediaQuery.padding.bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, bottomPad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      TKeys.rejectOrderTitle.tr,
                      style: AppTextStyles.heading4.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: onDismiss,
                    child: Container(
                      width: 28.r,
                      height: 28.r,
                      decoration: BoxDecoration(
                        color: AppColors.borderLight,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 16.sp,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: sectionGap),
              Text(
                TKeys.reasonForRejecting.tr,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryLight,
                ),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: reasonCtrl,
                maxLines: keyboardOpen ? 2 : 4,
                minLines: keyboardOpen ? 2 : 3,
                style: AppTextStyles.bodyMedium,
                textAlignVertical: TextAlignVertical.center,
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: TKeys.writeHint.tr,
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textHintLight,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 16.h,
                  ),
                ),
              ),
              SizedBox(height: sectionGap),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onReject,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(double.infinity, 48.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.reject.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
