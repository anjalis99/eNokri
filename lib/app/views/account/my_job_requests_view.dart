import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/my_job_requests_controller.dart';
import '../../routes/app_pages.dart';
import '../../services/profile_gate.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../widgets/job_request_card.dart';
import '../../widgets/need_work_button.dart';

class MyJobRequestsView extends GetView<MyJobRequestsController> {
  const MyJobRequestsView({super.key});

  Future<void> _openForm() async {
    final ok = await ProfileGate.ensureCanProceed(
      descriptionKey: 'complete_profile_for_job_request_desc',
    );
    if (!ok) return;
    Get.toNamed(Routes.jobRequestForm);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B4F96),
          foregroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: (MediaQuery.textScalerOf(context).scale(18) * 2.5 + 12)
              .clamp(kToolbarHeight, double.infinity),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
          leading: BackButton(onPressed: AppUtils.safeBack),
          title: Text(
            AppUtils.tr('my_job_requests_title'),
            maxLines: 2,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        bottomNavigationBar: Align(
          alignment: AlignmentDirectional.centerEnd,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: NeedWorkButton(
              onPressed: _openForm,
              label: AppUtils.tr('job_request_fab'),
            ),
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.hasError.value) {
            return _ErrorState(
              message: controller.errorMessage.value,
              onRetry: controller.fetchRequests,
            );
          }
          if (controller.requests.isEmpty) {
            return _EmptyState(onCreate: () => _openForm());
          }
          return RefreshIndicator(
            onRefresh: controller.fetchRequests,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              itemCount: controller.requests.length,
              itemBuilder: (_, index) {
                final request = controller.requests[index];
                return JobRequestCard(
                  request: request,
                  statusLabel: controller.statusLabelFor(request.status),
                  onTap: () async {
                    final refreshed = await Get.toNamed(
                      Routes.jobRequestDetail,
                      arguments: request,
                    );
                    if (refreshed == true) {
                      controller.fetchRequests();
                    }
                  },
                );
              },
            ),
          );
        }),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 72,
              color: AppColors.textGray.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'no_job_requests_yet'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'job_requests_appear_here'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: Text('create_job_request'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(fontSize: 14, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              child: Text('retry_fetch'.tr),
            ),
          ],
        ),
      ),
    );
  }
}
