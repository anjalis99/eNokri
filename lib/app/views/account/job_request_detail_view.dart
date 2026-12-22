import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/job_request_detail_controller.dart';
import '../../data/job_request_model.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../widgets/application_rejection_reason.dart';
import '../../widgets/expandable_description.dart';
import '../../widgets/job_request_status_chip.dart';

class JobRequestDetailView extends GetView<JobRequestDetailController> {
  const JobRequestDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.textDark,
              size: 28,
            ),
            onPressed: AppUtils.safeBack,
          ),
          title: Text(
            AppUtils.tr('job_request_detail_title'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          centerTitle: true,
        ),
        body: Obx(() {
          if (controller.isLoading.value && controller.request.value == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.hasError.value && controller.request.value == null) {
            return _ErrorState(
              message: controller.errorMessage.value,
              onRetry: controller.fetchDetail,
            );
          }

          final request = controller.request.value;
          if (request == null) {
            return const SizedBox.shrink();
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeaderCard(
                        request: request,
                        statusLabel: controller.statusLabelFor(request.status),
                      ),
                      if (request.isRejected &&
                          (!controller.isLoading.value ||
                              request.rejectionReason != null)) ...[
                        const SizedBox(height: 12),
                        _RejectionReasonCard(reason: request.rejectionReason),
                      ],
                      const SizedBox(height: 14),
                      _SectionCard(
                        title: AppUtils.tr('request_details'),
                        icon: Icons.description_outlined,
                        children: [
                          if (request.locationLabel.isNotEmpty)
                            _DetailRow(
                              icon: Icons.location_on_outlined,
                              label: AppUtils.tr('location'),
                              value: request.locationLabel,
                            ),
                          if (request.formattedSubmittedAt.isNotEmpty)
                            _DetailRow(
                              icon: Icons.schedule_outlined,
                              label: AppUtils.tr('submitted_on'),
                              value: request.formattedSubmittedAt,
                            ),
                          if (request.description.isNotEmpty)
                            _DetailRow(
                              icon: Icons.notes_outlined,
                              label: AppUtils.tr('job_request_description'),
                              value: request.description,
                              multiline: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _SectionCard(
                        title: AppUtils.tr('applicant_info'),
                        icon: Icons.person_outline,
                        children: [
                          if (request.fullName.isNotEmpty)
                            _DetailRow(
                              icon: Icons.badge_outlined,
                              label: AppUtils.tr('full_name'),
                              value: request.fullName,
                            ),
                          if (request.mobile.isNotEmpty)
                            _DetailRow(
                              icon: Icons.phone_outlined,
                              label: AppUtils.tr('mobile_number'),
                              value: request.mobile,
                            ),
                          if (request.formattedDob.isNotEmpty)
                            _DetailRow(
                              icon: Icons.cake_outlined,
                              label: AppUtils.tr('date_of_birth'),
                              value: request.formattedDob,
                            ),
                        ],
                      ),
                      if (request.canViewEmployerDetails) ...[
                        const SizedBox(height: 14),
                        if (controller.isLoading.value)
                          const Center(child: CircularProgressIndicator())
                        else if (controller.hasError.value)
                          _ErrorState(
                            message: controller.errorMessage.value,
                            onRetry: controller.fetchDetail,
                          )
                        else if (request.employerDetails == null)
                          _SectionCard(
                            title: AppUtils.tr('shortlisted_employer_details'),
                            icon: Icons.business_outlined,
                            children: [Text(AppUtils.tr('employer_details_unavailable'))],
                          )
                        else
                          _SectionCard(
                          title: AppUtils.tr('shortlisted_employer_details'),
                          icon: Icons.business_outlined,
                          children: [
                            _DetailRow(icon: Icons.business_outlined, label: AppUtils.tr('employer_company_name'), value: _provided(request.employerDetails?.companyName)),
                            _DetailRow(icon: Icons.person_outline, label: AppUtils.tr('employer_contact_name'), value: _provided(request.employerDetails?.contactName)),
                            _DetailRow(icon: Icons.phone_outlined, label: AppUtils.tr('employer_contact_number'), value: _provided(request.employerDetails?.phone)),
                            _DetailRow(icon: Icons.email_outlined, label: AppUtils.tr('employer_email'), value: _provided(request.employerDetails?.email)),
                            _DetailRow(icon: Icons.location_on_outlined, label: AppUtils.tr('employer_address'), value: _provided(request.employerDetails?.address), multiline: true),
                            _DetailRow(icon: Icons.location_city_outlined, label: AppUtils.tr('employer_city'), value: _provided(request.employerDetails?.city)),
                            if (request.employerDetails?.website.isNotEmpty == true)
                              _DetailRow(icon: Icons.language_outlined, label: AppUtils.tr('employer_website'), value: request.employerDetails!.website),
                            if (request.employerDetails?.industry.isNotEmpty == true)
                              _DetailRow(icon: Icons.work_outline, label: AppUtils.tr('employer_industry'), value: request.employerDetails!.industry),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // if (request.canCancel)
              //   Container(
              //     width: double.infinity,
              //     padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              //     decoration: BoxDecoration(
              //       color: Colors.white,
              //       boxShadow: [
              //         BoxShadow(
              //           color: Colors.black.withOpacity(0.05),
              //           blurRadius: 10,
              //           offset: const Offset(0, -2),
              //         ),
              //       ],
              //     ),
              //     child: Obx(
              //       () => SizedBox(
              //         width: double.infinity,
              //         height: 52,
              //         child: OutlinedButton(
              //           onPressed: controller.isCancelling.value
              //               ? null
              //               : () => _confirmCancel(context),
              //           style: OutlinedButton.styleFrom(
              //             foregroundColor: Colors.red.shade700,
              //             side: BorderSide(color: Colors.red.shade200),
              //             shape: RoundedRectangleBorder(
              //               borderRadius: BorderRadius.circular(14),
              //             ),
              //           ),
              //           child: controller.isCancelling.value
              //               ? const SizedBox(
              //                   width: 22,
              //                   height: 22,
              //                   child: CircularProgressIndicator(
              //                     strokeWidth: 2.5,
              //                   ),
              //                 )
              //               : Text(
              //                   AppUtils.tr('cancel_job_request'),
              //                   style: const TextStyle(
              //                     fontWeight: FontWeight.w600,
              //                     fontSize: 15,
              //                   ),
              //                 ),
              //         ),
              //       ),
              //     ),
              //   ),
            ],
          );
        }),
      ),
    );
  }

  String _provided(String? value) =>
      value == null || value.trim().isEmpty
          ? AppUtils.tr('not_provided')
          : value.trim();

  void _confirmCancel(BuildContext context) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppUtils.tr('cancel_job_request')),
        content: Text(AppUtils.tr('cancel_confirm_msg')),
        actions: [
          TextButton(onPressed: AppUtils.safeBack, child: Text(AppUtils.tr('no'))),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.cancelRequest();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(AppUtils.tr('yes')),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final JobRequestModel request;
  final String statusLabel;

  const _HeaderCard({required this.request, required this.statusLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.work_outline_rounded,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(
                      request.categoryName.isNotEmpty
                          ? request.categoryName
                          : AppUtils.tr('job_request'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                        height: 1.3,
                      ),
                    ),
                    JobRequestStatusChip(
                      status: request.status,
                      label: statusLabel,
                    ),
                  ],
                ),
                if (request.locationLabel.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: AppColors.textGray,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          request.locationLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectionReasonCard extends StatelessWidget {
  final String? reason;

  const _RejectionReasonCard({required this.reason});

  @override
  Widget build(BuildContext context) {
    final message = reason?.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.05),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ApplicationRejectionReason(
        reason: message == null || message.isEmpty
            ? 'job_request_rejection_reason_unavailable'.tr
            : message,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool multiline;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.textGray),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
                const SizedBox(height: 3),
                multiline
                    ? ExpandableDescription(
                        text: value,
                        maxLines: 3,
                        showChevron: false,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                          height: 1.45,
                        ),
                      )
                    : Text(
                        value,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                          height: 1.45,
                        ),
                      ),
              ],
            ),
          ),
        ],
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
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(fontSize: 14, color: AppColors.textGray),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              child: Text(AppUtils.tr('retry_fetch')),
            ),
          ],
        ),
      ),
    );
  }
}
