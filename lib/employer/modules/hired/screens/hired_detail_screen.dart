import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../localization/translation_keys.dart';
import '../../../models/hired_employer_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../widgets/status_chip_widget.dart';
import '../hired_detail_controller.dart';
import '../widgets/hired_card_widget.dart';

class HiredDetailScreen extends StatelessWidget {
  const HiredDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HiredDetailController>();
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
            TKeys.hiredCandidateDetail.tr,
            style: AppTextStyles.heading4,
          ),
          centerTitle: true,
        ),
        body: Obx(() {
          if (ctrl.isLoading && ctrl.item.value == null) {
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
          if (ctrl.isError && ctrl.item.value == null) {
            return AppErrorWidget(
              message: ctrl.errorMessage,
              onRetry: ctrl.loadDetail,
            );
          }
          final item = ctrl.item.value;
          if (item == null) return const SizedBox.shrink();
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: ctrl.loadDetail,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HiredCardWidget(item: item, isDetail: true),
                  SizedBox(height: 14.h),
                  _ContactSection(item: item),
                  if ((item.experienceLabel ?? '').trim().isNotEmpty ||
                      (item.qualification ?? '').trim().isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    _InfoSection(item: item),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ContactSection extends StatelessWidget {
  final HiredEmployerModel item;

  const _ContactSection({required this.item});

  @override
  Widget build(BuildContext context) {
    final hidden = item.contactHidden;
    final phone = hidden ? '' : (item.contactPhone ?? '').trim();
    final email = (item.contactEmail ?? '').trim();
    if (!hidden && phone.isEmpty && email.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.contact.tr,
            style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          if (hidden) ...[
            SizedBox(height: 10.h),
            StatusChip(
              status: 'not_available',
              customLabel: item.availabilityTag ?? TKeys.notAvailable.tr,
            ),
          ],
          if (phone.isNotEmpty) ...[
            SizedBox(height: 10.h),
            _ContactRow(
              icon: Icons.phone_outlined,
              text: phone,
              onTap: () => launchUrl(Uri.parse('tel:$phone')),
            ),
          ],
          if (email.isNotEmpty) ...[
            SizedBox(height: 8.h),
            _ContactRow(
              icon: Icons.email_outlined,
              text: email,
              onTap: () => launchUrl(Uri.parse('mailto:$email')),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final HiredEmployerModel item;

  const _InfoSection({required this.item});

  @override
  Widget build(BuildContext context) {
    final _ = Localizations.localeOf(context).languageCode;
    final expRaw = (item.experienceLabel ?? '').trim();
    final exp = expRaw.isEmpty ? '' : Helpers.experienceLabel(expRaw);
    final qual = (item.qualification ?? '').trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.additionalInfo.tr,
            style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          if (exp.isNotEmpty) ...[
            SizedBox(height: 10.h),
            _InfoRow(label: TKeys.experience.tr, value: exp),
          ],
          if (qual.isNotEmpty) ...[
            SizedBox(height: 8.h),
            _InfoRow(label: TKeys.qualification.tr, value: qual),
          ],
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const _ContactRow({
    required this.icon,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Row(
          children: [
            Icon(icon, size: 18.sp, color: AppColors.primary),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100.w,
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textHintLight,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
