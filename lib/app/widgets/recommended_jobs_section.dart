import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/job_model.dart';
import '../themes/app_colors.dart';
import '../utils/seeker_scroll.dart';
import 'recommended_job_card.dart';

/// Title + optional subtitle + optional "See all" action.
class RecommendedSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showSeeAll;
  final VoidCallback? onSeeAll;
  final Color accent;

  const RecommendedSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showSeeAll = false,
    this.onSeeAll,
    this.accent = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final sub = subtitle?.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showSeeAll && onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              foregroundColor: accent,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 36),
            ),
            child: Text(
              'view_all'.tr,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

/// "Recommended for you" horizontal carousel shown inside the main list.
class RecommendedJobsSection extends StatelessWidget {
  static const double carouselHeight = 262;

  final List<JobModel> jobs;
  final String basedOn;
  final bool showSeeAll;
  final VoidCallback onSeeAll;
  final ValueChanged<JobModel> onJobTap;
  final Color accent;

  const RecommendedJobsSection({
    super.key,
    required this.jobs,
    required this.basedOn,
    required this.showSeeAll,
    required this.onSeeAll,
    required this.onJobTap,
    this.accent = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RecommendedSectionHeader(
          title: 'recommended_for_you'.tr,
          subtitle: basedOn.trim().isEmpty
              ? null
              : 'recommended_similar_to'.trParams({'name': basedOn.trim()}),
          showSeeAll: showSeeAll,
          onSeeAll: onSeeAll,
          accent: accent,
        ),
        const SizedBox(height: 10),
        if (jobs.length == 1)
          RecommendedJobCard(
            job: jobs.first,
            onTap: () => onJobTap(jobs.first),
          )
        else
          SizedBox(
            height: carouselHeight,
            child: PageView.builder(
              physics: SeekerScroll.horizontalPhysics,
              itemCount: jobs.length,
              itemBuilder: (_, i) => Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: double.infinity,
                  child: RecommendedJobCard(
                    job: jobs[i],
                    compact: true,
                    onTap: () => onJobTap(jobs[i]),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
