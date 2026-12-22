import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../candidates_controller.dart';
import '../../../models/candidate_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/app_back_button.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/status_chip_widget.dart';
import '../../../localization/translation_keys.dart';

class CandidateDetailScreen extends GetView<CandidatesController> {
  const CandidateDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! CandidateModel) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(TKeys.candidateProfile.tr, style: AppTextStyles.heading4),
          centerTitle: true,
        ),
        body: AppErrorWidget(message: TKeys.somethingWentWrong.tr),
      );
    }
    final CandidateModel candidate = args;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(TKeys.candidateProfile.tr, style: AppTextStyles.heading4),
        centerTitle: true,
        actions: [
          Obx(() {
            final saved = controller.isBookmarkSaved(candidate);
            return IconButton(
              icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded),
              tooltip: (saved ? TKeys.unsaveCandidate : TKeys.saveCandidate).tr,
              onPressed: controller.isBookmarkBusy(candidate)
                  ? null
                  : () => controller.toggleBookmark(candidate),
            );
          }),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile header
            Row(
              children: [
                CircleAvatar(
                  radius: 32.r,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: candidate.profilePhoto != null
                      ? NetworkImage(candidate.profilePhoto!)
                      : null,
                  child: candidate.profilePhoto == null
                      ? Text(
                          Helpers.initialsFromName(candidate.name),
                          style: AppTextStyles.heading3
                              .copyWith(color: AppColors.primary),
                        )
                      : null,
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(candidate.name, style: AppTextStyles.heading3),
                      if (candidate.currentRole != null)
                        Text(candidate.currentRole!,
                            style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textSecondaryLight)),
                      SizedBox(height: 4.h),
                      StatusChip(status: candidate.status),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 24.h),
            _buildSection(TKeys.contact.tr, [
              _infoRow(
                Icons.phone_outlined,
                candidate.phone ??
                    candidate.mobile ??
                    TKeys.notAvailable.tr,
              ),
              if (candidate.email != null)
                _infoRow(Icons.email_outlined, candidate.email!),
            ]),
            _buildSection(TKeys.applicationDetails.tr, [
              if (candidate.jobTitle != null)
                _infoRow(
                  Icons.work_outline_rounded,
                  TKeys.appliedFor.trParams({'title': candidate.jobTitle!}),
                ),
              if (candidate.appliedAt != null)
                _infoRow(
                  Icons.calendar_today_outlined,
                  TKeys.appliedOn.trParams({
                    'date': Helpers.formatDate(candidate.appliedAt!),
                  }),
                ),
              if (candidate.experience != null)
                _infoRow(
                  Icons.timeline_rounded,
                  Helpers.experienceLabel(candidate.experience),
                ),
              if (candidate.education != null)
                _infoRow(Icons.school_outlined, candidate.education!),
            ]),
            if (candidate.skills.isNotEmpty) ...[
              Text(TKeys.skills.tr, style: AppTextStyles.heading4),
              SizedBox(height: 8.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: candidate.skills
                    .map((s) => Chip(label: Text(s)))
                    .toList(),
              ),
              SizedBox(height: 16.h),
            ],
            // Status actions
            Text(TKeys.updateStatus.tr, style: AppTextStyles.heading4),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: ['shortlisted', 'hired', 'rejected']
                  .map(
                    (status) => OutlinedButton(
                      onPressed: () =>
                          controller.updateStatus(candidate.id, status),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            Helpers.statusColor(status),
                        side: BorderSide(
                            color: Helpers.statusColor(status)),
                      ),
                      child: Text(Helpers.statusLabel(status)),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.heading4),
        SizedBox(height: 8.h),
        ...rows,
        SizedBox(height: 16.h),
      ],
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        children: [
          Icon(icon, size: 16.sp, color: AppColors.primary),
          SizedBox(width: 8.w),
          Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
        ],
      ),
    );
  }
}
