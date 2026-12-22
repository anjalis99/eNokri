import 'package:get/get.dart';

import '../data/job_request_model.dart';
import '../data/job_request_repository.dart';
import '../utils/app_utils.dart';

class JobRequestDetailController extends GetxController {
  final JobRequestRepository _repository;

  JobRequestDetailController({JobRequestRepository? repository})
      : _repository = repository ?? JobRequestRepository();

  final Rx<JobRequestModel?> request = Rx<JobRequestModel?>(null);
  final isLoading = false.obs;
  final hasError = false.obs;
  final errorMessage = ''.obs;
  final isCancelling = false.obs;

  late final int _requestId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is JobRequestModel) {
      request.value = args;
      _requestId = args.id;
    } else if (args is int) {
      _requestId = args;
    } else {
      _requestId = 0;
      hasError.value = true;
      errorMessage.value = AppUtils.tr('something_went_wrong');
      return;
    }
    fetchDetail();
  }

  Future<void> fetchDetail() async {
    if (_requestId <= 0) return;
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    try {
      final detail = await _repository.fetchDetail(_requestId);
      if (detail != null) {
        request.value = detail;
      } else {
        hasError.value = true;
        errorMessage.value = AppUtils.tr('something_went_wrong');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> cancelRequest() async {
    final current = request.value;
    if (current == null || isCancelling.value) return;

    isCancelling.value = true;
    try {
      final error = await _repository.cancelRequirement(current.id);
      if (error == null) {
        AppUtils.showSuccess(AppUtils.tr('job_request_cancelled'));
        Get.back(result: true);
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
