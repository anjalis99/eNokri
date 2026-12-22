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
import '../../../widgets/employer_form_layout.dart';
import '../../../widgets/recruitment_components.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../widgets/status_chip_widget.dart';
import '../hired_detail_controller.dart';
import '../widgets/hired_card_widget.dart';

class HiredDetailScreen extends StatelessWidget {
  const HiredDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HiredDetailController>();
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.hiredCandidateDetail.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: RecruitmentContent(
        child: Obx(() {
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HiredCardWidget(item: item, isDetail: true),
                  const SizedBox(height: 14),
                  _ContactSection(item: item),
                  if ((item.experienceLabel ?? '').trim().isNotEmpty ||
                      (item.qualification ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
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

    return RecruitmentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.contact.tr,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (hidden) ...[
            const SizedBox(height: 10),
            StatusChip(
              status: 'not_available',
              customLabel: item.availabilityTag ?? TKeys.notAvailable.tr,
            ),
          ],
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ContactRow(
              icon: Icons.phone_outlined,
              text: phone,
              onTap: () => launchUrl(Uri.parse('tel:$phone')),
            ),
          ],
          if (email.isNotEmpty) ...[
            const SizedBox(height: 8),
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

    return RecruitmentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TKeys.additionalInfo.tr,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (exp.isNotEmpty) ...[
            const SizedBox(height: 10),
            _InfoRow(label: TKeys.experience.tr, value: exp),
          ],
          if (qual.isNotEmpty) ...[
            const SizedBox(height: 8),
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textSecondaryLight,
          ),
        ),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.bodyMedium),
      ],
    );
  }
}
