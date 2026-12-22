import 'package:flutter/material.dart';

import '../data/job_model.dart';
import 'browse_job_card.dart';
import 'recommendation_chip.dart';

/// Existing browse card + reason chip + "Category > Subcategory" line.
class RecommendedJobCard extends StatelessWidget {
  final JobModel job;
  final VoidCallback onTap;
  final bool compact;

  const RecommendedJobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasChip = RecommendationChip.labelFor(job).isNotEmpty;
    return BrowseJobCard(
      job: job,
      onTap: onTap,
      topBadge: hasChip
          ? Align(
              alignment: Alignment.centerLeft,
              child: RecommendationChip(job: job),
            )
          : null,
      showCategoryPath: true,
      titleMaxLines: compact ? 2 : null,
    );
  }
}
