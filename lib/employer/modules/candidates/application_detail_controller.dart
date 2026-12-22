import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../shared/rejection_reason.dart';
import '../../localization/translation_keys.dart';
import '../../core/base_controller.dart';
import '../../models/candidate_model.dart';
import '../../models/job_shortlist_state.dart';
import '../../models/home_job_activity.dart';
import '../../models/messaging_model.dart';
import '../../repositories/candidate_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/candidate_availability.dart';
import '../../utils/candidate_bookmark_identity.dart';
import '../../utils/helpers.dart';
import '../../widgets/common_dialog.dart';
import '../dashboard/dashboard_controller.dart';
import '../jobs/job_detail_controller.dart';
import '../jobs/jobs_controller.dart';

class ApplicationDetailController extends BaseController {
  static ApplicationDetailController get to => Get.find();

  ApplicationDetailController({CandidateRepository? repository})
      : _repo = repository ?? CandidateRepository();

  final CandidateRepository _repo;

  final appData = Rxn<Map<String, dynamic>>();
  String? _submittedRejectionReason;
  final messaging = Rxn<MessagingModel>();
  final isSaved = false.obs;
  final isSavingBookmark = false.obs;
  bool _bookmarkConfirmed = false;
  void Function(String, bool)? _onBookmarkChanged;

  // Message
  final messageCtrl = TextEditingController();
  final messageFocusNode = FocusNode();
  final isSendingMessage = false.obs;
  final canSendMessage = true.obs;

  String jobId = '';
  String applicationId = '';
  String userId = '';
  bool fromSaved = false;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    jobId = _id(args['jobId'] ?? args['job_id']);
    applicationId = _id(args['applicationId'] ?? args['application_id']);
    userId = _id(args['userId'] ?? args['user_id']);
    fromSaved = args['fromSaved'] == true;
    _onBookmarkChanged = args['onBookmarkChanged'] as void Function(String, bool)?;
    final preview = args['preview'];
    if (preview is Map) {
      final map = _normalizeDetail(Map<String, dynamic>.from(preview));
      appData.value = map;
      _fillIdsFrom(map);
      isSaved.value = _asBool(map['is_saved']) ?? fromSaved;
    } else if (fromSaved) {
      isSaved.value = true;
    }
    loadDetail();
  }

  String _id(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty || text == 'null' || text == '0') return '';
    return text;
  }

  bool? _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1' || v == 'yes') return true;
      if (v == 'false' || v == '0' || v == 'no') return false;
    }
    return null;
  }

  bool get hasApplicationContext =>
      jobId.isNotEmpty && applicationId.isNotEmpty;

  DashboardController? get _dashboard => Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : null;

  JobDetailsController? get _openJobDetail {
    if (!Get.isRegistered<JobDetailsController>() ||
        Get.isPrepared<JobDetailsController>()) {
      return null;
    }
    final detail = Get.find<JobDetailsController>();
    return detail.jobId == jobId ? detail : null;
  }

  JobShortlistState? get _shortlists =>
      _dashboard?.shortlists ?? _openJobDetail?.shortlists;

  String _pickUserId(Map<String, dynamic> data) =>
      candidateBookmarkUserId(data, savedProfile: fromSaved);

  void _fillIdsFrom(Map<String, dynamic> data) {
    if (jobId.isEmpty) jobId = _id(data['job_id'] ?? data['jobId']);
    if (applicationId.isEmpty) {
      // Saved-list `id` is the bookmark/user row — never treat it as applicationId
      // or Shortlist/Reject/message APIs fire and can kick the employer session out.
      applicationId = _id(
        data['application_id'] ??
            data['applicationId'] ??
            (fromSaved ? null : data['id']),
      );
    }
    if (userId.isEmpty) {
      userId = _pickUserId(data);
    }
  }

  Map<String, dynamic> _unwrapPayload(Map<String, dynamic> data) {
    var merged = Map<String, dynamic>.from(data);
    for (final key in ['candidate', 'user', 'profile', 'item']) {
      final nested = data[key];
      if (nested is! Map) continue;
      final nestedMap = Map<String, dynamic>.from(nested);
      // Prefer non-empty nested values over null/empty top-level keys.
      nestedMap.forEach((k, v) {
        final existing = merged[k];
        final existingEmpty = existing == null ||
            (existing is String && existing.trim().isEmpty) ||
            existing.toString() == 'null';
        if (existingEmpty && v != null) {
          merged[k] = v;
        }
      });
    }
    return merged;
  }

  Map<String, dynamic> _normalizeDetail(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(_unwrapPayload(data));
    if (_nonEmpty(normalized['full_name']) == null &&
        _nonEmpty(normalized['name']) != null) {
      normalized['full_name'] = normalized['name'];
    }
    final resolvedUserId = _pickUserId(data);
    if (resolvedUserId.isNotEmpty) {
      normalized['user_id'] = resolvedUserId;
    }
    final saved = _asBool(normalized['is_saved']);
    if (saved != null) normalized['is_saved'] = saved;
    // Nested blocks can refill a hidden mobile/resume during unwrap.
    return CandidateAvailability.stripContact(normalized);
  }

  bool get isContactHidden => CandidateAvailability.isContactHidden(appData.value);

  String? get availabilityTag => CandidateAvailability.tag(appData.value);

  void _applyDetail(Map<String, dynamic> data) {
    final normalized = _normalizeDetail(data);
    _fillIdsFrom(normalized);
    final shortlists = _shortlists;
    final status = Helpers.resolveCandidateStatus(normalized);
    final candidateReason = candidateRejectionReasonFromJson(normalized) ??
        candidateRejectionReasonFromJson(appData.value ?? const {});
    if (candidateReason != null) {
      normalized['candidate_rejection_reason'] = candidateReason;
    }
    if (status == 'rejected') {
      final reason = rejectionReasonFromJson(normalized, allowGenericReason: true) ??
          _submittedRejectionReason ??
          rejectionReasonFromJson(appData.value ?? const {});
      if (reason != null) normalized['rejection_reason'] = reason;
    }
    if (status == 'hired' || status == 'rejected') {
      shortlists?.remove(jobId, applicationId);
    }
    appData.value = shortlists?.hasConfirmed(jobId, applicationId) == true
        ? JobShortlistState.asShortlisted(normalized)
        : normalized;
    if (!fromSaved && !_bookmarkConfirmed && !isSavingBookmark.value) {
      isSaved.value = _asBool(normalized['is_saved']) ?? isSaved.value;
    }
    _parseMessaging(normalized);
  }

  void _applyCandidateDetail(CandidateModel candidate) {
    final map = candidate.toJson();
    map['full_name'] = candidate.name;
    if (candidate.mobile != null) {
      map['mobile_display'] = candidate.mobile;
    }
    final current = appData.value;
    if (current != null) {
      for (final key in CandidateAvailability.availabilityKeys) {
        if (current.containsKey(key)) map.putIfAbsent(key, () => current[key]);
      }
    }
    _applyDetail(map);
  }

  String _resolveCandidateId([Map<String, dynamic>? source]) {
    final data = source ?? appData.value ?? {};
    return _id(data['candidate_id'] ?? data['candidateId']);
  }

  Future<void> _maybeEnrichApplicationDetail() async {
    if (!hasApplicationContext) return;
    try {
      final result = await _repo.getApplicationDetail(
        jobId: jobId,
        applicationId: applicationId,
      );
      if (result.success && result.data != null) {
        _applyDetail(result.data!);
      }
    } catch (_) {
      // Keep saved/preview data when application detail is unavailable.
    }
  }

  Future<void> loadDetail({bool showLoading = true}) async {
    if (showLoading && appData.value == null) setLoading();
    try {
      if (fromSaved) {
        await _loadSavedCandidateDetail();
        return;
      }
      if (hasApplicationContext) {
        await _loadApplicationDetail();
        return;
      }
      await _loadSavedCandidateDetail();
    } catch (e) {
      if (appData.value != null) {
        setSuccess();
        return;
      }
      handleException(e);
    }
  }

  Future<void> _loadApplicationDetail() async {
    final result = await _repo.getApplicationDetail(
      jobId: jobId,
      applicationId: applicationId,
    );
    if (result.success && result.data != null) {
      _applyDetail(result.data!);
      setSuccess();
    } else if (appData.value != null) {
      setSuccess();
    } else {
      setError(result.message);
    }
  }

  Future<void> _loadSavedCandidateDetail() async {
    if (userId.isNotEmpty) {
      final result = await _repo.getSavedCandidateDetail(userId);
      if (result.success && result.data != null) {
        _applyDetail(result.data!);
        await _maybeEnrichApplicationDetail();
        setSuccess();
        return;
      }
    }

    final candidateId = _resolveCandidateId();
    if (candidateId.isNotEmpty) {
      final result = await _repo.getCandidateDetail(candidateId);
      if (result.success && result.data != null) {
        _applyCandidateDetail(result.data!);
        await _maybeEnrichApplicationDetail();
        setSuccess();
        return;
      }
    }

    if (appData.value != null) {
      setSuccess();
      return;
    }

    setError(TKeys.somethingWentWrong.tr);
  }

  void _parseMessaging(Map<String, dynamic> data) {
    final application = data['application'];
    final raw = data['messaging'] ??
        (application is Map ? application['messaging'] : null);
    if (raw is Map<String, dynamic>) {
      messaging.value = MessagingModel.fromJson(raw);
      _syncCanSendMessage();
      return;
    }

    // Fallback when messaging block is absent — build from top-level keys.
    final employerText = _nonEmpty(data['employer_response']);
    final userText = _userResponseText(data);
    if (employerText == null && userText == null) {
      messaging.value = null;
      _syncCanSendMessage();
      return;
    }

    messaging.value = MessagingModel(
      applicationId: data['application_id'] as int? ?? 0,
      jobId: 0,
      state: '',
      employerMessage: MessagingMessageModel(
        from: 'employer',
        label: 'Your message',
        text: employerText,
        isPresent: employerText != null,
        sentAtDisplay: _nonEmpty(data['employer_responded_at_display']),
      ),
      userResponse: MessagingMessageModel(
        from: 'user',
        label: 'Candidate response',
        text: userText,
        isPresent: userText != null,
        sentAtDisplay: _nonEmpty(data['user_responded_at_display']),
      ),
      ui: MessagingUi(
        showEmployerMessage: employerText != null,
        showUserResponse: userText != null,
        showRespondInput: employerText == null,
        userHasReplied: data['has_user_responded'] as bool? ?? false,
        employerHasMessage: employerText != null,
      ),
      canRespond: false,
      hasUserResponded: data['has_user_responded'] as bool? ?? false,
      hasEmployerMessage: employerText != null,
      respondPlaceholder: 'Write a message...',
    );
    _syncCanSendMessage();
  }

  void dismissMessageInput() {
    if (messageFocusNode.hasFocus) {
      messageFocusNode.unfocus();
    }
  }

  void _syncCanSendMessage() {
    canSendMessage.value = _computeCanSendMessage();
  }

  bool _computeCanSendMessage() {
    if (!hasApplicationContext) return false;
    if (hasEmployerSentMessage) return false;
    final m = messaging.value;
    if (m != null) return m.ui.showRespondInput;
    return true;
  }

  String? _nonEmpty(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  String get employerMessageText {
    final fromMessaging = messaging.value?.employerMessage.text?.trim();
    if (fromMessaging != null && fromMessaging.isNotEmpty) return fromMessaging;
    return _nonEmpty(appData.value?['employer_response']) ?? '';
  }

  String get userMessageText {
    final fromMessaging = messaging.value?.userResponse.text?.trim();
    if (fromMessaging != null && fromMessaging.isNotEmpty) return fromMessaging;
    return _userResponseText(appData.value ?? const {}) ?? '';
  }

  String? _userResponseText(Map<String, dynamic> data) {
    final application = data['application'];
    final value = data['user_response'] ??
        (application is Map ? application['user_response'] : null);
    final text = value is Map ? value['text'] ?? value['message'] : value;
    return text is String ? _nonEmpty(text) : null;
  }

  String? get employerMessageTime =>
      messaging.value?.employerMessage.sentAtDisplay ??
      _nonEmpty(appData.value?['employer_responded_at_display']);

  String? get userMessageTime =>
      messaging.value?.userResponse.sentAtDisplay ??
      _nonEmpty(appData.value?['user_responded_at_display']);

  String get employerMessageLabel =>
      messaging.value?.employerMessage.label ?? 'Your message';

  String get userMessageLabel =>
      messaging.value?.userResponse.label ?? 'Candidate response';

  /// Employer can send only one message per application.
  bool get hasEmployerSentMessage {
    final m = messaging.value;
    if (m != null) {
      if (m.hasEmployerMessage ||
          m.ui.employerHasMessage ||
          m.employerMessage.isPresent) {
        return true;
      }
    }
    return employerMessageText.isNotEmpty;
  }

  bool get canShortlist =>
      appData.value?['can_shortlist'] as bool? ??
      (appData.value?['actions'] as Map<String, dynamic>?)?['can_shortlist']
          as bool? ??
      false;

  bool get canReject =>
      appData.value?['can_reject'] as bool? ??
      (appData.value?['actions'] as Map<String, dynamic>?)?['can_reject']
          as bool? ??
      false;

  Future<void> toggleSave() async {
    if (isClosed || isSavingBookmark.value) return;
    final data = appData.value ?? {};
    final resolvedUserId = fromSaved && userId.isNotEmpty
        ? userId
        : _pickUserId(data);
    final target = resolvedUserId.isNotEmpty ? resolvedUserId : userId;
    if (target.isEmpty) {
      showError(TKeys.candidateBookmarkMissingId.tr);
      return;
    }

    final saving = !isSaved.value;
    isSavingBookmark.value = true;
    try {
      final result = saving
          ? await _repo.saveApplicationCandidate(target)
          : await _repo.unsaveApplicationCandidate(target);
      if (result.success) {
        _onBookmarkChanged?.call(target, saving);
        if (isClosed) return;
        _bookmarkConfirmed = true;
        userId = target;
        isSaved.value = saving;
        appData.value = {
          ...?appData.value,
          'user_id': target,
          'is_saved': saving,
        };
        showSuccess((saving ? TKeys.candidateSaved : TKeys.candidateUnsaved).tr);
      } else if (!isClosed) {
        showError(result.message);
      }
    } catch (e) {
      if (!isClosed) handleException(e);
    } finally {
      if (!isClosed) isSavingBookmark.value = false;
    }
  }

  final isDownloading = false.obs;

  Future<void> downloadResume() async {
    if (isDownloading.value || isContactHidden) return;
    final resume = appData.value?['resume'] as Map<String, dynamic>?;
    if (resume == null) {
      showError('No resume available');
      return;
    }
    final rawUrl = resume['file_url'] as String? ??
        resume['url'] as String? ??
        resume['download_url'] as String? ??
        resume['path'] as String?;
    if (rawUrl == null || rawUrl.isEmpty) {
      showError('Resume URL not available');
      return;
    }
    final fileName = (resume['file_name'] as String?)?.isNotEmpty == true
        ? resume['file_name'] as String
        : 'resume_${DateTime.now().millisecondsSinceEpoch}.pdf';
    try {
      isDownloading.value = true;
      // Prefer public Downloads dir, fall back to app external storage
      Directory? dir;
      if (Platform.isAndroid) {
        dir = Directory('/storage/emulated/0/Download');
        if (!dir.existsSync()) {
          dir = await getExternalStorageDirectory();
        }
      } else {
        dir = await getApplicationDocumentsDirectory();
      }
      final savePath = '${dir!.path}/$fileName';
      final dio = Dio();
      await dio.download(
        rawUrl,
        savePath,
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      showSuccess('Resume saved to Downloads folder');
    } catch (e) {
      showError('Download failed. Please try again.');
    } finally {
      isDownloading.value = false;
    }
  }

  /// 'applied' | 'under_review' | 'shortlisted' | 'hired' | 'rejected'
  String get candidateTab {
    // Saved Candidates is a bookmark list — no hire/shortlist/reject bar unless
    // this profile is also a real job application with both IDs.
    if (!hasApplicationContext) return '';
    final data = appData.value ?? {};
    final tab = data['candidate_tab']?.toString() ?? '';
    return Helpers.resolveCandidateStatus(data, tab: tab);
  }

  Future<void> underReview() async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.underReviewDialogTitle.tr,
      message: TKeys.underReviewDialogMessage.tr,
      confirmLabel: TKeys.underReview.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final result = await _repo.updateApplicationStatus(
        jobId: jobId,
        applicationId: applicationId,
        action: 'review',
      );
      if (result.success) {
        showSuccess(
            result.message.isNotEmpty ? result.message : 'Candidate moved to under review.');
        await loadDetail();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> hire() async {
    if (!hasApplicationContext) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    final confirmed = await AppCommonDialog.show(
      title: TKeys.hireDialogTitle.tr,
      message: TKeys.hireDialogMessage.tr,
      confirmLabel: TKeys.hire.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final countBeforeHire = _dashboard?.homeActivityCount(
        jobId,
        JobActivityStage.hired,
      );
      final result = await _repo.updateApplicationStatus(
        jobId: jobId,
        applicationId: applicationId,
        action: 'hire',
      );
      if (result.success) {
        showSuccess(TKeys.candidateHiredSuccess.tr);
        _recordHomeActivity(
          JobActivityStage.hired,
          countBeforeAction: countBeforeHire,
        );
        _shortlists?.remove(jobId, applicationId);
        await loadDetail();
        await _refreshEmployerJobLists();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<void> shortlist() async {
    if (!hasApplicationContext) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    final confirmed = await AppCommonDialog.show(
      title: TKeys.shortlistDialogTitle.tr,
      message: TKeys.shortlistDialogMessage.tr,
      confirmLabel: TKeys.shortlist.tr,
      cancelLabel: TKeys.cancel.tr,
    );
    if (confirmed != true) return;
    try {
      final result = await _repo.updateApplicationStatus(
        jobId: jobId,
        applicationId: applicationId,
        action: 'shortlist',
      );
      if (result.success) {
        showSuccess(TKeys.candidateShortlisted.tr);
        _recordShortlist();
        await loadDetail();
        await _refreshEmployerJobLists();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  void _recordShortlist() {
    final current = appData.value ?? <String, dynamic>{};
    final detail = _openJobDetail;
    if (detail != null) {
      detail.recordShortlist(applicationId, current);
    } else {
      _recordHomeActivity(JobActivityStage.shortlisted);
      final dashboard = _dashboard;
      if (dashboard != null) {
        dashboard.shortlists.confirm(
          jobId,
          applicationId,
          current,
          currentCount: dashboard.shortlistedCountFor(jobId),
        );
      }
    }
    appData.value = JobShortlistState.asShortlisted(current);
  }

  void _recordHomeActivity(JobActivityStage stage, {int? countBeforeAction}) {
    _dashboard?.recordJobActivity(
      jobId,
      applicationId,
      stage,
      jobTitle: appData.value?['job_title']?.toString() ?? '',
      countBeforeAction: countBeforeAction,
    );
  }

  Future<void> reject() async {
    if (!hasApplicationContext) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    final reason = await _showRejectReasonSheet();
    if (reason == null) return;
    try {
      final result = await _repo.updateApplicationStatus(
        jobId: jobId,
        applicationId: applicationId,
        action: 'reject',
        reason: reason,
      );
      if (result.success) {
        _submittedRejectionReason = reason;
        _openJobDetail?.rememberRejectionReason(applicationId, reason);
        showSuccess(TKeys.candidateRejected.tr);
        _shortlists?.remove(jobId, applicationId);
        await loadDetail();
        await _refreshEmployerJobLists();
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    }
  }

  Future<String?> _showRejectReasonSheet() async {
    final reasonCtrl = TextEditingController();
    final context = Get.context;
    if (context == null) return null;

    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _RejectSheet(
        reasonCtrl: reasonCtrl,
        onReject: () {
          Navigator.of(sheetContext).pop(reasonCtrl.text.trim());
        },
        onDismiss: () => Navigator.of(sheetContext).pop(null),
      ),
    );
  }

  Future<void> sendMessage() async {
    if (!hasApplicationContext) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    if (!canSendMessage.value) {
      showError(TKeys.messageAlreadySent.tr);
      return;
    }
    final text = messageCtrl.text.trim();
    if (text.isEmpty) return;
    dismissMessageInput();
    isSendingMessage.value = true;
    try {
      final result = await _repo.sendApplicationMessage(
        jobId: jobId,
        applicationId: applicationId,
        message: text,
      );
      if (result.success) {
        messageCtrl.clear();
        dismissMessageInput();
        canSendMessage.value = false;
        await loadDetail(showLoading: false);
        showSuccess(
          result.message.isNotEmpty ? result.message : TKeys.messageSent.tr,
        );
      } else {
        showError(result.message);
      }
    } catch (e) {
      handleException(e);
    } finally {
      isSendingMessage.value = false;
    }
  }

  @override
  void onClose() {
    messageFocusNode.dispose();
    messageCtrl.dispose();
    super.onClose();
  }

  Future<void> _refreshEmployerJobLists() async {
    if (Get.isRegistered<JobsController>()) {
      await Get.find<JobsController>()
          .loadJobs(refresh: true, showLoading: false);
    }
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().loadDashboard(showLoading: false);
    }
    await _openJobDetail?.loadJobDetails(isTabSwitch: true);
  }
}

// ─────────────────────────── Reject Sheet ────────────────────────────────────

class _RejectSheet extends StatelessWidget {
  final TextEditingController reasonCtrl;
  final VoidCallback onReject;
  final VoidCallback onDismiss;

  const _RejectSheet({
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
                      'Reason For Rejecting',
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
                'Reason',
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
                  hintText: TKeys.writeReasonHere.tr,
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
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(double.infinity, 48.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    'Reject',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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
