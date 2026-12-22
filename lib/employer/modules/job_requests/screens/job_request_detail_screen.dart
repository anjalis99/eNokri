import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../localization/translation_keys.dart';
import '../../../models/user_requirement_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/employer_form_layout.dart';
import '../../../widgets/recruitment_components.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../widgets/status_chip_widget.dart';
import '../job_request_detail_controller.dart';
import '../widgets/job_request_card_widget.dart';
import '../widgets/job_request_user_sections.dart';

class JobRequestDetailScreen extends StatefulWidget {
  const JobRequestDetailScreen({super.key});

  @override
  State<JobRequestDetailScreen> createState() => _JobRequestDetailScreenState();
}

class _JobRequestDetailScreenState extends State<JobRequestDetailScreen> {
  late final EmployerJobRequestDetailController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = Get.find<EmployerJobRequestDetailController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.jobRequestDetail.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: RecruitmentContent(
        child: Column(
          children: [
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading && ctrl.requirement.value == null) {
                  return ListView(
                    padding: EdgeInsets.all(16.w),
                    children: List.generate(
                      3,
                      (_) => Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: ShimmerLoader(height: 140, borderRadius: 12),
                      ),
                    ),
                  );
                }
                if (ctrl.isError && ctrl.requirement.value == null) {
                  return AppErrorWidget(
                    message: ctrl.errorMessage,
                    onRetry: ctrl.loadDetail,
                  );
                }
                final req = ctrl.requirement.value;
                if (req == null) return const SizedBox.shrink();
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: ctrl.loadDetail,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _StatusTabs(ctrl: ctrl),
                        const SizedBox(height: 16),
                        JobRequestCardWidget(request: req, isDetail: true),
                        const SizedBox(height: 14),
                        _ContactSection(request: req),
                        const SizedBox(height: 14),
                        JobRequestUserSections(
                          data: req.displayData,
                          ctrl: ctrl,
                        ),
                        if (req.additionalDisplayFields.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _AdditionalInfoSection(request: req),
                        ],
                        if ((req.rejectionReason ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _RejectionSection(reason: req.rejectionReason!),
                        ],
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                );
              }),
            ),
            _BottomActions(ctrl: ctrl),
          ],
        ),
      ),
    );
  }
}

class _StatusTabs extends StatelessWidget {
  final EmployerJobRequestDetailController ctrl;
  const _StatusTabs({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Rebuild when language changes.
      final _ = Get.locale?.languageCode;
      final status = ctrl.statusTab;
      final tabs = [
        ('pending', TKeys.statusPending.tr),
        ('shortlisted', TKeys.shortlisted.tr),
        ('hired', TKeys.statusHired.tr),
        ('rejected', TKeys.rejected.tr),
      ];

      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (key, label) in tabs)
            RecruitmentStagePill(label: label, selected: status == key),
        ],
      );
    });
  }
}

class _ContactSection extends StatelessWidget {
  final UserRequirementModel request;
  const _ContactSection({required this.request});

  @override
  Widget build(BuildContext context) {
    final hidden = request.contactHidden;
    final phone = hidden ? '' : (request.contactPhone ?? '').trim();
    final email = (request.contactEmail ?? '').trim();
    if (!hidden && phone.isEmpty && email.isEmpty) {
      return const SizedBox.shrink();
    }

    return RecruitmentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(TKeys.contact.tr, style: AppTextStyles.heading3),
          const SizedBox(height: 12),
          if (hidden) ...[
            StatusChip(
              status: 'not_available',
              customLabel: request.availabilityTag ?? TKeys.notAvailable.tr,
            ),
            if (email.isNotEmpty) const SizedBox(height: 12),
          ],
          if (phone.isNotEmpty)
            _InfoRow(
              icon: Icons.phone_outlined,
              label: TKeys.contactNumber.tr,
              value: phone,
              onTap: () => _launchPhone(phone),
            ),
          if (email.isNotEmpty)
            _InfoRow(
              icon: Icons.email_outlined,
              label: TKeys.emailId.tr,
              value: email,
              onTap: () => _launchEmail(email),
            ),
        ],
      ),
    );
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _launchEmail(String email) async {
    final uri = Uri.parse('mailto:$email');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}

class _AdditionalInfoSection extends StatelessWidget {
  final UserRequirementModel request;
  const _AdditionalInfoSection({required this.request});

  @override
  Widget build(BuildContext context) {
    return RecruitmentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(TKeys.additionalInformation.tr, style: AppTextStyles.heading3),
          const SizedBox(height: 12),
          ...request.additionalDisplayFields.map(
            (field) => _InfoRow(
              icon: Icons.info_outline,
              label: field.key,
              value: field.value,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.sp, color: AppColors.textHintLight),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textHintLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: onTap != null
                        ? AppColors.primary
                        : AppColors.textPrimaryLight,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return InkWell(onTap: onTap, child: child);
  }
}

class _RejectionSection extends StatelessWidget {
  final String reason;
  const _RejectionSection({required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.rejectionReason.tr,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          Text(reason, style: AppTextStyles.bodyMedium.copyWith(height: 1.4)),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  final EmployerJobRequestDetailController ctrl;
  const _BottomActions({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!ctrl.hasActions) return const SizedBox.shrink();

      final busy = ctrl.isActionLoading.value;
      final isHired = ctrl.isHired;
      if (!isHired && ctrl.isContactHidden) {
        return const SizedBox.shrink();
      }
      final canShortlist = ctrl.canShortlist;
      final canHire = ctrl.canHire;
      final canReject = ctrl.canReject;

      return RecruitmentActions(
        footer: true,
        busy: !isHired && busy,
        primaryLabel: isHired
            ? TKeys.statusHired.tr
            : canHire
            ? TKeys.hire.tr
            : canShortlist
            ? TKeys.shortlist.tr
            : null,
        onPrimary: isHired || busy
            ? null
            : canHire
            ? ctrl.hire
            : canShortlist
            ? ctrl.shortlist
            : null,
        secondaryLabel: canReject && !isHired ? TKeys.reject.tr : null,
        onSecondary: canReject && !isHired ? ctrl.reject : null,
      );
    });
  }
}
