import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../shared/rejection_reason.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/job_model.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';
import '../utils/application_status_utils.dart';
import 'home_controller.dart';
import 'my_jobs_controller.dart';

class JobDetailController extends GetxController {
  JobDetailController({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  final ApiService _apiService;
  late final JobModel job;
  final _employerName = ''.obs;
  final _categoryLabel = ''.obs;

  String get employerName => _employerName.value.isEmpty
      ? job.employer
      : _employerName.value;
  String get categoryLabel => _categoryLabel.value.isEmpty
      ? job.categoryLabel
      : _categoryLabel.value;
  final isApplying = false.obs;
  final isCheckingAvailability = false.obs;
  final _alreadyApplied = false.obs;
  Future<void>? _availabilityRequest;
  final savedResumeUrl = ''.obs;
  final isLoadingResume = false.obs;
  final _applicationAvailability = Rxn<JobApplicationAvailability>();
  bool _applyRejectedAsClosed = false;
  final _detailOutcome = Rxn<({String status, String? reason})>();

  String? get rejectionReason {
    final detail = _detailOutcome.value;
    final application = Get.isRegistered<MyJobsController>()
        ? Get.find<MyJobsController>().applicationForJob(job.id)
        : null;
    final status = application?.status ?? detail?.status ?? job.applicationStatus;
    if (status != 'rejected') return null;
    return application?.rejectionReason ??
        detail?.reason ??
        job.applicationRejectionReason;
  }

  String? get applicationBlockMessageKey {
    final application = Get.isRegistered<MyJobsController>()
        ? Get.find<MyJobsController>().applicationForJob(job.id)
        : null;
    if (_alreadyApplied.value || job.hasApplied ||
        ApplicationStatusUtils.isUserApplicationStatus(job.applicationStatus) ||
        (application != null &&
            ApplicationStatusUtils.isUserApplicationStatus(application.status))) {
      return 'job_already_applied';
    }
    return switch (_applicationAvailability.value) {
      JobApplicationAvailability.closed => 'job_apply_closed',
      JobApplicationAvailability.filled => 'job_vacancies_filled',
      JobApplicationAvailability.limitReached => 'job_application_limit_reached',
      _ => null,
    };
  }

  String get applicationActionLabelKey => switch (applicationBlockMessageKey) {
    'job_already_applied' => 'status_applied',
    'job_application_limit_reached' => 'job_application_limit_reached',
    null => isCheckingAvailability.value ? 'job_checking_availability' : 'apply_now',
    _ => 'job_applications_unavailable',
  };

  Future<void>? _resumePreferencesRequest;
  bool _resumePreferencesLoaded = false;
  ({String url, Future<Uint8List?> bytes})? _resumeDownload;
  http.Client? _resumeDownloadClient;

  Worker? _reopenApplyWorker;

  @override
  void onInit() {
    super.onInit();
    // Job Details has no inputs — never keep keyboard from previous search.
    AppUtils.hideKeyboard();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppUtils.hideKeyboard();
    });
    final args = Get.arguments;
    if (args is! JobModel) {
      job = JobModel(
        id: 0,
        title: '',
        employer: '',
        location: '',
        jobType: '',
        experience: '',
        salaryDisplay: '',
        date: '',
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppUtils.showError('something_went_wrong'.tr);
        AppUtils.safeBack();
      });
      return;
    }
    job = args;
    _applicationAvailability.value = job.applicationAvailability;
    unawaited(refreshApplicationAvailability());
    if (applicationBlockMessageKey == null) prepareSavedResume();
    // onInit runs inside JobDetailView.build (lazyPut); updating HomeController
    // Rx now would rebuild job-card Obx widgets mid-frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed) _markJobViewed();
    });

    _reopenApplyWorker = ever<bool>(ProfileCompletionFlow.reopenApplySheet, (open) {
      if (!open) return;
      ProfileCompletionFlow.reopenApplySheet.value = false;
      AppUtils.closeDialog();
      // Stay on Job Detail — refresh profile resume for Apply auto-fill.
      // Do NOT reopen the Apply Now bottom sheet.
      Future.delayed(const Duration(milliseconds: 80), () {
        if (isClosed) return;
        AppUtils.closeDialog();
        _resumePreferencesLoaded = false;
        _resumeDownload = null;
        _resumeDownloadClient?.close();
        prepareSavedResume();
      });
    });
  }

  @override
  void onClose() {
    _reopenApplyWorker?.dispose();
    _resumeDownloadClient?.close();
    _resumeDownload = null;
    super.onClose();
  }

  void _markJobViewed() {
    if (!Get.isRegistered<HomeController>()) return;
    Get.find<HomeController>().markJobViewed(job.id);
  }

  Future<void> refreshApplicationAvailability() =>
      _availabilityRequest ??= _loadApplicationAvailability().whenComplete(
        () => _availabilityRequest = null,
      );

  Future<void> _loadApplicationAvailability() async {
    if (isClosed) return;
    isCheckingAvailability.value = true;
    try {
      final res = await _apiService.getWithAuth(ApiConfig.jobDetailEndpoint(job.id));
      if (isClosed || _applyRejectedAsClosed || res is! Map || res['success'] != true) {
        return;
      }
      final data = res['data'];
      if (data is! Map) return;
      final detail = data['job'] ?? data;
      if (detail is! Map<String, dynamic>) return;
      final labels = <String, dynamic>{...data.cast(), ...detail};
      _employerName.value = JobModel.employerNameFromJson(labels);
      _categoryLabel.value = JobModel.categoryLabelFromJson(labels);
      final applicationData = <String, dynamic>{...detail, ...data.cast()};
      final status = ApplicationStatusUtils.fromJson(applicationData).status;
      if (JobModel.hasAppliedFlag(applicationData)) _alreadyApplied.value = true;
      if (ApplicationStatusUtils.isUserApplicationStatus(status)) {
        _alreadyApplied.value = true;
        _detailOutcome.value = (
          status: status,
          reason: status == 'rejected'
              ? rejectionReasonFromJson(applicationData, allowGenericReason: true)
              : null,
        );
      }
      final availability = JobApplicationAvailability.fromJobJson(
        {...data.cast<String, dynamic>(), ...detail},
        fallbackCapacity: job.applicationCapacity,
      );
      if (availability != null) _applicationAvailability.value = availability;
    } catch (_) {
      // Keep availability from the listing when the detail request fails.
    } finally {
      if (!isClosed) isCheckingAvailability.value = false;
    }
  }

  void prepareSavedResume() {
    if (UserStorage().userType.toLowerCase() == 'uneducated') return;
    if (!_resumePreferencesLoaded) {
      unawaited(refreshSavedResume());
    } else if (savedResumeUrl.value.isNotEmpty) {
      unawaited(_savedResumeBytes(savedResumeUrl.value));
    }
  }

  Future<void> refreshSavedResume() => _resumePreferencesRequest ??=
      _loadSavedResume().whenComplete(() => _resumePreferencesRequest = null);

  Future<void> _loadSavedResume() async {
    isLoadingResume.value = true;
    try {
      final res = await _apiService
          .getWithAuth(ApiConfig.jobPreferencesEndpoint)
          .timeout(const Duration(seconds: 15));
      if (isClosed || res['success'] != true) return;
      final data = res['data'] as Map<String, dynamic>;
      final url = (data['resume'] as String?)?.trim() ?? '';
      if (url != savedResumeUrl.value) {
        _resumeDownloadClient?.close();
        _resumeDownload = null;
      }
      savedResumeUrl.value = url;
      _resumePreferencesLoaded = true;
      if (url.isNotEmpty) unawaited(_savedResumeBytes(url));
    } catch (_) {
      // The applicant can still select a local PDF.
    } finally {
      if (!isClosed) isLoadingResume.value = false;
    }
  }

  /// [dob] must be in yyyy-MM-dd format.
  Future<void> applyForJob({
    required String fullName,
    required String mobile,
    required String dob,
    required String description,
    required String resumePath,
  }) async {
    // ProfileGate already ran when opening the sheet — do NOT open another
    // dialog here (it breaks snackbars / can close the bottom sheet).

    if (isApplying.value || isClosed) return;
    final blocked = applicationBlockMessageKey;
    if (blocked != null) {
      AppUtils.showError(AppUtils.tr(blocked));
      return;
    }
    final isEducated = UserStorage().userType.toLowerCase() == 'educated';
    isApplying.value = true;
    try {
      final fields = <String, String>{
        'job_id': job.id.toString(),
        'full_name': fullName,
        'mobile': mobile,
        'date_of_birth': dob,
      };
      if (description.trim().isNotEmpty) {
        fields['description'] = description.trim();
      }

      // Attach profile location when available (backend may require it).
      final storage = UserStorage();
      if (storage.cityId > 0) {
        fields['city_id'] = storage.cityId.toString();
      }
      if (storage.localityId > 0) {
        fields['locality_id'] = storage.localityId.toString();
      }

      http.MultipartFile? attachment;
      if (resumePath.isEmpty && savedResumeUrl.value.isNotEmpty) {
        final bytes = await _savedResumeBytes(savedResumeUrl.value);
        if (isClosed) return;
        if (bytes == null && isEducated) {
          AppUtils.showError('saved_resume_download_failed'.tr);
          return;
        }
        if (bytes != null) {
          attachment = http.MultipartFile.fromBytes(
            'resume',
            bytes,
            filename: 'resume.pdf',
          );
        }
      }

      if (isEducated && resumePath.isEmpty && attachment == null) {
        AppUtils.showError(AppUtils.tr('resume_required'));
        return;
      }

      await refreshApplicationAvailability();
      if (isClosed) return;
      if (applicationBlockMessageKey case final blocked?) {
        AppUtils.showError(AppUtils.tr(blocked));
        return;
      }
      final res = await _apiService.postMultipartWithFileAndAuth(
        ApiConfig.jobApplyEndpoint(job.id),
        fields: fields,
        filePath: resumePath,
        fileFieldName: 'resume',
        attachment: attachment,
      );

      if (isClosed) return;

      if (res is Map && res['success'] == true) {
        _alreadyApplied.value = true;
        _markJobViewed();
        if (Get.isBottomSheetOpen == true) Get.back();
        // Refresh My Jobs list.
        if (Get.isRegistered<MyJobsController>()) {
          Get.find<MyJobsController>().fetchApplications();
        }
        // Pop back to the Home screen and switch to the My Jobs tab.
        Get.until((route) => route.settings.name == Routes.home);
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().tabIndex.value = 3;
        }
        AppUtils.showSuccess(AppUtils.tr('application_submitted'));
      } else {
        final raw = AppUtils.apiErrorMessage(res);
        if (ProfileCompletionFlow.isIncompleteProfileMessage(raw)) {
          AppUtils.showWarning(raw);
          ProfileCompletionFlow.navigateFromIncompleteMessage(raw);
        } else {
          AppUtils.showError(_applyErrorMessage(raw));
        }
      }
    } on TimeoutException {
      if (!isClosed) AppUtils.showError('request_timeout'.tr);
    } catch (e) {
      if (isClosed) return;
      final raw = e.toString().trim().isEmpty
          ? AppUtils.tr('something_went_wrong')
          : e.toString();
      if (ProfileCompletionFlow.isIncompleteProfileMessage(raw)) {
        AppUtils.showWarning(raw);
        ProfileCompletionFlow.navigateFromIncompleteMessage(raw);
      } else {
        AppUtils.showError(_applyErrorMessage(raw));
      }
    } finally {
      if (!isClosed) isApplying.value = false;
    }
  }

  /// Map known API apply errors to clearer, user-friendly copy.
  String _applyErrorMessage(String raw) {
    final text = raw.trim().toLowerCase();
    if (text.isEmpty || text == 'null') {
      return AppUtils.tr('something_went_wrong');
    }
    final availability = JobApplicationAvailability.fromApplyError(text);
    if (availability != null) {
      _applyRejectedAsClosed = true;
      _applicationAvailability.value = availability;
      return AppUtils.tr(applicationBlockMessageKey!);
    }
    if (text.contains('already applied') ||
        text.contains('already have applied') ||
        text.contains('duplicate application')) {
      _alreadyApplied.value = true;
      return AppUtils.tr('job_already_applied');
    }
    return raw.trim();
  }

  Future<Uint8List?> _savedResumeBytes(String url) {
    final cached = _resumeDownload;
    if (cached != null && cached.url == url) return cached.bytes;

    final client = http.Client();
    _resumeDownloadClient?.close();
    _resumeDownloadClient = client;
    final download = _downloadSavedResume(client, url).then((bytes) {
      if (identical(_resumeDownloadClient, client)) {
        _resumeDownloadClient = null;
        if (bytes == null) _resumeDownload = null;
      }
      return bytes;
    });
    _resumeDownload = (url: url, bytes: download);
    return download;
  }

  Future<Uint8List?> _downloadSavedResume(http.Client client, String url) async {
    try {
      final uri = Uri.parse(AppUtils.resolveMediaUrl(url));
      final apiUri = Uri.parse(ApiConfig().baseUrl);
      final user = UserStorage();
      final response = await client.get(
        uri,
        headers: {
          'Accept': 'application/pdf, application/octet-stream',
          if (uri.origin == apiUri.origin && user.token.isNotEmpty)
            'Authorization': '${user.tokenType} ${user.token}',
        },
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      }
    } catch (_) {
      // A later submit can retry the download or use a newly selected PDF.
    } finally {
      client.close();
    }
    return null;
  }

  /// Convert stored dob (yyyy-MM-dd) to display string (dd/MM/yyyy)
  String get dobDisplay {
    final raw = UserStorage().dob;
    if (raw.isEmpty) return '';
    final parts = raw.split('-');
    if (parts.length == 3) return '${parts[2]}/${parts[1]}/${parts[0]}';
    return raw;
  }

  /// dob in yyyy-MM-dd format for API
  String get dobForApi => UserStorage().dob;
}
