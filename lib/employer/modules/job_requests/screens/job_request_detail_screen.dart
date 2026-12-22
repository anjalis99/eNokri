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
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.screenBackground,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20.sp,
              color: Colors.black87,
            ),
            onPressed: () => AppNavigator.back(),
          ),
          title: Text(
            TKeys.jobRequestDetail.tr,
            style: AppTextStyles.heading4.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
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
                    padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusTabs(ctrl: ctrl),
                        SizedBox(height: 16.h),
                        JobRequestCardWidget(request: req, isDetail: true),
                        SizedBox(height: 14.h),
                        _ContactSection(request: req),
                        SizedBox(height: 14.h),
                        JobRequestUserSections(
                          data: req.displayData,
                          ctrl: ctrl,
                        ),
                        if (req.additionalDisplayFields.isNotEmpty) ...[
                          SizedBox(height: 14.h),
                          _AdditionalInfoSection(request: req),
                        ],
                        if ((req.rejectionReason ?? '').trim().isNotEmpty) ...[
                          SizedBox(height: 14.h),
                          _RejectionSection(reason: req.rejectionReason!),
                        ],
                        SizedBox(height: 8.h),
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

      return Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children:
              tabs.map((tab) {
                final isActive = status == tab.$1;
                return Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(24.r),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      tab.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color:
                            isActive
                                ? Colors.white
                                : AppColors.textSecondaryLight,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                );
              }).toList(),
        ),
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

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.contactNumber.tr,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
          if (hidden) ...[
            StatusChip(
              status: 'not_available',
              customLabel: request.availabilityTag ?? TKeys.notAvailable.tr,
            ),
            if (email.isNotEmpty) SizedBox(height: 12.h),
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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.additionalInformation.tr,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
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
                SizedBox(height: 2.h),
                Text(
                  value,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color:
                        onTap != null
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
    return GestureDetector(onTap: onTap, child: child);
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
          SizedBox(height: 8.h),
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

      return Container(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderLight)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isHired)
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.45,
                    ),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.statusHired.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
            else if (canShortlist || canHire)
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : (canHire ? ctrl.hire : ctrl.shortlist),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.45,
                    ),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: busy
                      ? SizedBox(
                          width: 22.w,
                          height: 22.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          canHire ? TKeys.hire.tr : TKeys.shortlist.tr,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            if (canReject && !isHired) ...[
              if (canShortlist || canHire) SizedBox(height: 10.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton(
                  onPressed: busy ? null : ctrl.reject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: busy
                          ? AppColors.primary.withValues(alpha: 0.4)
                          : AppColors.primary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    TKeys.reject.tr,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: busy
                          ? AppColors.primary.withValues(alpha: 0.4)
                          : AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
