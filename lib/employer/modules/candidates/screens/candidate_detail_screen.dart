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
import '../../../widgets/employer_form_layout.dart';
import '../../../widgets/recruitment_components.dart';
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
        appBar: employerFormAppBar(
          context,
          TKeys.candidateProfile.tr,
          const AppBackButton(),
        ),
        body: AppErrorWidget(message: TKeys.somethingWentWrong.tr),
      );
    }
    final CandidateModel candidate = args;
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.candidateProfile.tr,
        const AppBackButton(),
        trailing: Obx(() {
          final saved = controller.isBookmarkSaved(candidate);
          return IconButton(
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
            ),
            tooltip: (saved ? TKeys.unsaveCandidate : TKeys.saveCandidate).tr,
            onPressed: controller.isBookmarkBusy(candidate)
                ? null
                : () => controller.toggleBookmark(candidate),
          );
        }),
      ),
      body: RecruitmentContent(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile header
              RecruitmentCard(
                child: Row(
                  children: [
                    RecruitmentAvatar(
                      photo: candidate.profilePhoto,
                      initials: Helpers.initialsFromName(candidate.name),
                      size: 56,
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(candidate.name, style: AppTextStyles.heading3),
                          if (candidate.currentRole != null)
                            Text(
                              candidate.currentRole!,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textSecondaryLight,
                              ),
                            ),
                          SizedBox(height: 4.h),
                          StatusChip(status: candidate.status),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              _buildSection(TKeys.contact.tr, [
                _infoRow(
                  Icons.phone_outlined,
                  candidate.phone ?? candidate.mobile ?? TKeys.notAvailable.tr,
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
                          minimumSize: const Size(0, 48),
                          textStyle: AppTextStyles.buttonSmall,
                          foregroundColor: Helpers.statusColor(status),
                          side: BorderSide(color: Helpers.statusColor(status)),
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
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RecruitmentCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppTextStyles.heading3),
            ),
            const SizedBox(height: 8),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RecruitmentMeta(icon: icon, label: text),
    );
  }
}
