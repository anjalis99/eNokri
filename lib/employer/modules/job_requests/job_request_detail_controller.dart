import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/hired_employer_model.dart';
import '../../models/user_requirement_model.dart';
import '../../network/api_exception.dart';
import '../../repositories/user_requirement_repository.dart';
import '../../storage/app_preferences.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/candidate_availability.dart';
import '../../utils/user_friendly_message.dart';
import '../../widgets/common_dialog.dart';
import '../hired/hired_controller.dart';
import '../job_requests/job_requests_controller.dart';
import '../jobs/jobs_controller.dart';
import '../main/main_controller.dart';

void _hireDebug(String message, [Object? data]) {
  if (kDebugMode) debugPrint('[Job request] ${message.split(' — ').first}');
}

class EmployerJobRequestDetailController extends BaseController {
  EmployerJobRequestDetailController({UserRequirementRepository? repository})
    : _repo = repository ?? UserRequirementRepository();

  static EmployerJobRequestDetailController get to => Get.find();

  final UserRequirementRepository _repo;
  final requirement = Rxn<UserRequirementModel>();
  final isActionLoading = false.obs;
  final _hireDenied = false.obs;
  final _hirePermission = RxnBool();
  final isDownloading = false.obs;

  Map<String, dynamic> get displayData =>
      requirement.value?.displayData ?? const {};

  late String requirementId;

  @override
  void onInit() {
    super.onInit();
    _parseArguments();
    if (requirement.value != null) {
      loadDetail(showLoading: false);
    } else {
      loadDetail();
    }
  }

  void _parseArguments() {
    final args = Get.arguments;
    if (args is Map<String, dynamic>) {
      requirementId = args['id']?.toString() ?? '';
      final preview = args['preview'];
      if (preview is UserRequirementModel) {
        requirement.value = preview;
        _hirePermission.value = _explicitHirePermission(preview);
        if (requirementId.isEmpty) {
          final fromRaw = UserRequirementModel.resolveActionId(preview.raw);
          requirementId = fromRaw.isNotEmpty ? fromRaw : preview.id;
        }
        _restoreHiredIfNeeded();
        setSuccess();
      }
      _hireDebug('open detail', {
        'requirementId': requirementId,
        'previewId': requirement.value?.id,
        'status': requirement.value?.status,
        'statusLabel': requirement.value?.statusLabel,
        'normalized': requirement.value?.normalizedStatus,
        'isHired': isHired,
        'canHire': canHire,
        'canShortlist': canShortlist,
        'rawKeys': requirement.value?.raw.keys.toList(),
        'hired_employer_id': requirement.value?.raw['hired_employer_id'],
        'hired_at': requirement.value?.raw['hired_at'],
      });
      return;
    }
    requirementId = args?.toString() ?? '';
    _hireDebug('open detail (raw args)', requirementId);
  }

  void _syncRequirementId(UserRequirementModel model) {
    // Keep the id that opened this screen / already worked for shortlist.
    // Replacing it with nested payload ids caused hire 404.
    if (requirementId.isNotEmpty) return;
    final fromRaw = UserRequirementModel.resolveActionId(model.raw);
    final next = fromRaw.isNotEmpty
        ? fromRaw
        : (model.id.isNotEmpty ? model.id : '');
    if (next.isNotEmpty) requirementId = next;
  }

  // Check raw eligibility because older responses omit the permission flag.
  bool? _explicitHirePermission(UserRequirementModel model) {
    final actions = model.raw['actions'];
    final flag = model.raw['can_hire'] ?? (actions is Map ? actions['can_hire'] : null);
    return flag is bool ? flag : null;
  }

  bool _handleHireDenial(String action, String message, {int? statusCode}) {
    if (action != 'hire') return false;
    if (statusCode != 403 &&
        !message.toLowerCase().contains('not available for your account')) {
      return false;
    }
    _hireDenied.value = true;
    showError(TKeys.hireUnavailableForAccount.tr);
    return true;
  }

  String get statusTab {
    final current = requirement.value;
    if (current == null) return 'pending';
    if (current.normalizedStatus == 'hired') return 'hired';
    final id = current.id.isNotEmpty ? current.id : requirementId;
    if (id.isNotEmpty && AppPreferences.getHiredStaffIds().contains(id)) {
      return 'hired';
    }
    return current.normalizedStatus;
  }

  bool get isHired => statusTab == 'hired';

  bool get isContactHidden {
    final current = requirement.value;
    if (current == null) return false;
    return current.contactHidden == true ||
        CandidateAvailability.isContactHidden(current.raw);
  }

  bool get canShortlist =>
      !isHired && !isContactHidden && statusTab == 'pending';

  bool get canHire {
    final current = requirement.value;
    return current != null &&
        !_hireDenied.value &&
        _hirePermission.value != false &&
        !isHired &&
        !isContactHidden &&
        statusTab == 'shortlisted';
  }

  bool get canReject =>
      !isHired &&
      !isContactHidden &&
      (statusTab == 'pending' || statusTab == 'shortlisted');

  bool get hasActions =>
      canShortlist || canHire || canReject || isHired;

  void _applyStatusAfterAction(String action, {String? reason}) {
    final current = requirement.value;
    if (current == null) return;

    switch (action) {
      case 'shortlist':
        requirement.value = current.copyWith(
          status: 'shortlisted',
          statusLabel: TKeys.shortlisted.tr,
          canShortlist: false,
          canHire: true,
          canReject: true,
        );
        break;
      case 'hire':
        requirement.value = current.copyWith(
          status: 'hired',
          statusLabel: TKeys.statusHired.tr,
          canShortlist: false,
          canHire: false,
          canReject: false,
        );
        break;
      case 'reject':
        requirement.value = current.copyWith(
          status: 'rejected',
          statusLabel: TKeys.rejected.tr,
          rejectionReason: reason ?? current.rejectionReason,
          canShortlist: false,
          canHire: false,
          canReject: false,
        );
        break;
    }
  }

  UserRequirementModel? _parseUpdatedRequirement(Map<String, dynamic>? data) {
    if (data == null) return null;
    try {
      return UserRequirementModel.fromDetailJson(data);
    } catch (_) {
      return null;
    }
  }

  void _ensureStatusAfterAction(String action, {String? reason}) {
    final expected = switch (action) {
      'shortlist' => 'shortlisted',
      'hire' => 'hired',
      'reject' => 'rejected',
      _ => null,
    };
    if (expected != null && statusTab != expected) {
      _applyStatusAfterAction(action, reason: reason);
    }
  }

  Future<void> loadDetail({bool showLoading = true}) async {
    if (requirementId.isEmpty) {
      setError(TKeys.somethingWentWrong.tr);
      return;
    }
    if (showLoading) setLoading();
    try {
      final result = await _repo.getUserRequirementDetail(requirementId);
      if (isClosed) return;
      if (result.success && result.data != null) {
        final detail = result.data!;
        final current = requirement.value;
        final permission = _explicitHirePermission(detail);
        if (permission != null) _hirePermission.value = permission;
        if (showLoading && permission == true) {
          _hireDenied.value = false;
        }
        requirement.value = current != null ? current.mergeWith(detail) : detail;
        _syncRequirementId(requirement.value!);
        _restoreHiredIfNeeded();
        setSuccess();
        _syncListItem();
      } else if (requirement.value == null) {
        setError(result.message.isNotEmpty
            ? result.message
            : TKeys.somethingWentWrong.tr);
      } else {
        _restoreHiredIfNeeded();
      }
    } catch (e) {
      if (requirement.value == null) {
        handleException(e);
      } else {
        _restoreHiredIfNeeded();
      }
    }
  }

  /// API often keeps requirement status "active" after hire — restore hired UI.
  void _restoreHiredIfNeeded() {
    final current = requirement.value;
    if (current == null) return;
    if (current.normalizedStatus == 'hired') return;
    final id = current.id.isNotEmpty ? current.id : requirementId;
    final locallyHired =
        id.isNotEmpty && AppPreferences.getHiredStaffIds().contains(id);
    final markerHired = UserRequirementModel.hasHireMarker(current.raw);
    if (!locallyHired && !markerHired) return;
    requirement.value = current.copyWith(
      status: 'hired',
      statusLabel: TKeys.statusHired.tr,
      canShortlist: false,
      canHire: false,
      canReject: false,
    );
  }

  void _syncListItem() {
    final current = requirement.value;
    if (current == null) return;
    if (Get.isRegistered<JobRequestsController>()) {
      Get.find<JobRequestsController>().updateRequestInList(current);
    }
  }

  Future<void> _syncHiredList() async {
    final current = requirement.value;
    if (current != null && current.normalizedStatus == 'hired') {
      final payload = <String, dynamic>{
        ...current.raw,
        'id': current.id,
        'status': 'hired',
        'status_label': current.statusLabel ?? 'Hired',
        'user_name': current.userName,
        'full_name': current.userName,
        'category': current.category,
        'job_details': current.jobDetails,
        'description': current.jobDetails,
        'email': current.contactEmail,
        'city_name': current.cityName,
        'state_name': current.stateName,
        'profile_photo': current.profilePhoto,
        'experience_label': current.experienceLabel,
        'qualification': current.qualification,
        'address': current.address,
        'location': current.locationLabel,
        'location_display': current.locationLabel,
        'hired_at': DateTime.now().toIso8601String(),
      };
      AppPreferences.saveHiredStaffItem(payload);

      if (Get.isRegistered<HiredController>()) {
        final hired = Get.find<HiredController>();
        hired.prependOrUpdate(HiredEmployerModel.fromJson(payload));
        await hired.loadHired(refresh: true, showLoading: false);
        // Keep optimistic row if API still returns active/null hire fields.
        hired.prependOrUpdate(HiredEmployerModel.fromJson(payload));
      }
    } else if (Get.isRegistered<HiredController>()) {
      await Get.find<HiredController>().loadHired(
        refresh: true,
        showLoading: false,
      );
    }
  }

  /// Close detail and open My Jobs → Hired Staff list.
  void _navigateToHiredStaff() {
    if (!Get.isRegistered<HiredController>()) {
      Get.put(HiredController());
    }
    if (Get.isRegistered<JobsController>()) {
      Get.find<JobsController>().openJobsSubTab(3);
    }
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().changeTab(1);
    }
    // Pop detail after tab jump is queued so Hired list is ready underneath.
    Future.microtask(() {
      if (Get.key.currentState?.canPop() == true) {
        Get.back();
      }
    });
  }

  Future<void> downloadResume() async {
    if (isDownloading.value || isContactHidden) return;
    final resume = UserRequirementModel.resumeFromData(displayData);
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

  Future<void> shortlist() async {
    _hireDebug('shortlist() tapped', {
      'requirementId': requirementId,
      'modelId': requirement.value?.id,
      'canShortlist': canShortlist,
      'statusTab': statusTab,
    });
    if (isActionLoading.value || !canShortlist) {
      _hireDebug('shortlist() blocked');
      return;
    }
    isActionLoading.value = true;
    try {
      final confirmed = await AppCommonDialog.show(
        title: TKeys.shortlistDialogTitle.tr,
        message: TKeys.shortlistDialogMessage.tr,
        confirmLabel: TKeys.shortlist.tr,
        cancelLabel: TKeys.cancel.tr,
      );
      _hireDebug('shortlist dialog confirmed', confirmed);
      if (confirmed != true) return;
      await _performAction(
        'shortlist',
        successFallback: TKeys.candidateShortlisted.tr,
        alreadyLocked: true,
      );
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> hire() async {
    _hireDebug('hire() tapped', {
      'requirementId': requirementId,
      'modelId': requirement.value?.id,
      'isHired': isHired,
      'canHire': canHire,
      'statusTab': statusTab,
      'busy': isActionLoading.value,
    });
    if (isActionLoading.value || isHired || !canHire) {
      _hireDebug('hire() blocked');
      return;
    }
    isActionLoading.value = true;
    try {
      final confirmed = await AppCommonDialog.show(
        title: TKeys.hireDialogTitle.tr,
        message: TKeys.hireDialogMessage.tr,
        confirmLabel: TKeys.hire.tr,
        cancelLabel: TKeys.cancel.tr,
      );
      _hireDebug('hire dialog confirmed', confirmed);
      if (confirmed != true) return;
      await _performAction(
        'hire',
        successFallback: TKeys.candidateHiredSuccess.tr,
        alreadyLocked: true,
      );
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> reject() async {
    if (isActionLoading.value || isHired || !canReject) return;
    isActionLoading.value = true;
    try {
      final reason = await _showRejectReasonSheet();
      if (reason == null || reason.trim().isEmpty) return;
      await _performAction(
        'reject',
        reason: reason.trim(),
        successFallback: TKeys.candidateRejected.tr,
        alreadyLocked: true,
      );
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> _performAction(
    String action, {
    String? reason,
    required String successFallback,
    bool alreadyLocked = false,
  }) async {
    if (!alreadyLocked) {
      if (isActionLoading.value) return;
      isActionLoading.value = true;
    }
    _hireDebug('POST status start', {
      'action': action,
      'requirementId': requirementId,
      'modelId': requirement.value?.id,
      'reason': reason,
    });
    try {
      final result = await _repo.updateStatus(
        requirementId: requirementId,
        action: action,
        reason: reason,
      );
      _hireDebug('POST status response', {
        'action': action,
        'success': result.success,
        'message': result.message,
        'dataKeys': result.data?.keys.toList(),
        'dataId': result.data?['id'],
        'dataStatus': result.data?['status'],
        'dataStatusLabel': result.data?['status_label'],
        'hired_employer_id': result.data?['hired_employer_id'],
        'hired_at': result.data?['hired_at'],
        'data': result.data,
      });
      if (result.success) {
        // Lock UI immediately — block repeat taps.
        _applyStatusAfterAction(action, reason: reason);
        final parsed = _parseUpdatedRequirement(result.data);
        if (action == 'shortlist') {
          _hirePermission.value = parsed == null ? null : _explicitHirePermission(parsed);
        }
        if (parsed != null) {
          // Keep stable id; merge fields only.
          final keepId = requirementId;
          requirement.value = requirement.value?.mergeWith(parsed) ?? parsed;
          if (keepId.isNotEmpty) requirementId = keepId;
          _syncRequirementId(requirement.value!);
        }
        _ensureStatusAfterAction(action, reason: reason);
        _hireDebug('after apply status', {
          'requirementId': requirementId,
          'statusTab': statusTab,
          'isHired': isHired,
          'modelStatus': requirement.value?.status,
          'normalized': requirement.value?.normalizedStatus,
        });
        showSuccess(successFallback);

        // Post-success work must not surface as hire/shortlist failure (404 toast).
        try {
          await loadDetail(showLoading: false);
          _ensureStatusAfterAction(action, reason: reason);
          _syncListItem();
          if (Get.isRegistered<JobRequestsController>()) {
            await Get.find<JobRequestsController>().loadRequests(
              refresh: true,
              showLoading: false,
            );
          }
        } catch (e) {
          _hireDebug('post-success side-effect error (ignored)', e);
          _ensureStatusAfterAction(action, reason: reason);
          _syncListItem();
        }

        if (action == 'hire') {
          try {
            await _syncHiredList();
          } catch (e) {
            _hireDebug('sync hired list error (ignored)', e);
            final current = requirement.value;
            if (current != null) {
              AppPreferences.saveHiredStaffItem({
                ...current.raw,
                'id': current.id.isNotEmpty ? current.id : requirementId,
                'status': 'hired',
                'status_label': 'Hired',
              });
            }
          }
          _hireDebug('navigate to Hired Staff');
          _navigateToHiredStaff();
        } else if (action == 'shortlist') {
          // Status tabs update immediately via _applyStatusAfterAction above.
          _hireDebug('shortlist done — statusTab=${statusTab}');
        }
      } else {
        _hireDebug('POST status failed (success=false)', result.message);
        if (_handleHireDenial(action, result.message, statusCode: result.statusCode)) {
          return;
        }
        showError(
          result.message.isNotEmpty
              ? result.message
              : TKeys.somethingWentWrong.tr,
        );
      }
    } catch (e) {
      _hireDebug('POST status EXCEPTION', {
        'action': action,
        'requirementId': requirementId,
        'error': e.toString(),
        if (e is ApiException) ...{
          'statusCode': e.statusCode,
          'type': e.type.toString(),
          'message': e.message,
          'data': e.data,
        },
      });
      if (e is ApiException) {
        if (_handleHireDenial(action, e.message, statusCode: e.statusCode)) {
          return;
        }
        final msg = e.message.trim().isNotEmpty
            ? UserFriendlyMessage.fromException(e)
            : TKeys.somethingWentWrong.tr;
        _hireDebug('showing error to user', msg);
        showError(msg);
      } else {
        handleException(e);
      }
    } finally {
      if (!alreadyLocked) {
        isActionLoading.value = false;
      }
    }
  }



  Future<String?> _showRejectReasonSheet() async {
    final context = Get.context;
    if (context == null) return null;
    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _RejectSheet(
        onReject: (text) => Navigator.of(sheetContext).pop(text),
        onDismiss: () => Navigator.of(sheetContext).pop(null),
      ),
    );
  }
}

class _RejectSheet extends StatefulWidget {
  final ValueChanged<String> onReject;
  final VoidCallback onDismiss;

  const _RejectSheet({
    required this.onReject,
    required this.onDismiss,
  });

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final reasonCtrl = TextEditingController();

  @override
  void dispose() {
    reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final viewInsets = mediaQuery.viewInsets;
    final keyboardOpen = viewInsets.bottom > 0;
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
                      TKeys.reasonForRejecting.tr,
                      style: AppTextStyles.heading4.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onDismiss,
                    child: Container(
                      width: 28.r,
                      height: 28.r,
                      decoration: const BoxDecoration(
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
              SizedBox(height: 16.h),
              TextField(
                controller: reasonCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: TKeys.reasonForRejecting.tr,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: () {
                    final text = reasonCtrl.text.trim();
                    if (text.isNotEmpty) widget.onReject(text);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.reject.tr,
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
