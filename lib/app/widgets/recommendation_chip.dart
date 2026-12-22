import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/job_model.dart';
import '../data/job_recommendation.dart';
import '../themes/app_colors.dart';

/// Small chip on recommended cards explaining why the job is shown.
class RecommendationChip extends StatelessWidget {
  final JobModel job;

  const RecommendationChip({super.key, required this.job});

  /// Localised reason label; falls back to the server `label` for unknown
  /// reasons. Empty when there is nothing meaningful to show.
  static String labelFor(JobModel job) {
    final rec = job.recommendation;
    if (rec == null) return '';
    switch (rec.reason) {
      case JobRecommendation.sameRole:
        return 'rec_reason_same_role'.tr;
      case JobRecommendation.similarRole:
        return 'rec_reason_similar_role'.tr;
      case JobRecommendation.titleMatch:
        final value = rec.matchedWith.isNotEmpty ? rec.matchedWith : job.title;
        return 'rec_reason_title_match'.trParams({'value': value});
      case JobRecommendation.relatedRole:
        return 'rec_reason_related_role'.tr;
      case JobRecommendation.sameCategory:
        final category = job.categoryName.isNotEmpty
            ? job.categoryName
            : rec.matchedWith;
        return 'rec_reason_same_category'.trParams({'category': category});
      default:
        return rec.label;
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = labelFor(job);
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 12,
            color: AppColors.primary,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
