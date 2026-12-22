import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../data/job_category_model.dart';
import '../routes/app_pages.dart';
import '../services/jobs_badge_logic.dart';
import '../themes/app_colors.dart';

class CategoryCard extends StatelessWidget {
  final JobCategory category;
  final int index;
  final VoidCallback? onTap;

  const CategoryCard({
    required this.category,
    this.index = 0,
    this.onTap,
    super.key,
  });

  static const List<int> _bgColors = [
    0xFFE6F9F0,
    0xFFFFF0E6,
    0xFFFFF8E1,
    0xFFFFE8E8,
    0xFFF3E8FF,
    0xFFF0E8FF,
    0xFFE0F7F5,
    0xFFEBF3FF,
  ];
  static const List<int> _accentColors = [
    0xFF1B8A5A,
    0xFFE67E22,
    0xFFD4A017,
    0xFFC0392B,
    0xFF7B2D8E,
    0xFF9B59B6,
    0xFF00897B,
    0xFF2456AE,
  ];

  /// Always open parent category jobs (`parent_category_id`).
  /// Subcategories are filtered via chips on the jobs screen.
  static void openCategoryJobs(JobCategory category) {
    Get.toNamed(
      Routes.categoryJobs,
      arguments: {
        'categoryId': category.id,
        'categoryName': category.displayName,
        if (category.subcategories.isNotEmpty)
          'subcategories': List<SubcategoryModel>.from(category.subcategories),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = Color(_bgColors[index % _bgColors.length]);
    final accentColor = Color(_accentColors[index % _accentColors.length]);
    final label = category.displayName;
    final firstLetter = label.isNotEmpty ? label[0].toUpperCase() : '?';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap ?? () => openCategoryJobs(category),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Obx(() {
          final home = Get.isRegistered<HomeController>()
              ? Get.find<HomeController>()
              : null;
          final unseenCount =
              home?.newJobsCountForCategory(category.id) ?? 0;
          final badgeLabel = JobsBadgeLogic.formatLabel(unseenCount);

          const iconSize = 50.0;
          final gap = unseenCount > 0 ? 8.0 : 10.0;

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: category.image != null && category.image!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: CachedNetworkImage(
                              imageUrl: category.image!,
                              fit: BoxFit.cover,
                              width: iconSize,
                              height: iconSize,
                              memCacheWidth: (iconSize * 2).round(),
                              memCacheHeight: (iconSize * 2).round(),
                              fadeInDuration: Duration.zero,
                              fadeOutDuration: Duration.zero,
                              placeholder: (_, __) => Center(
                                child: Text(
                                  firstLetter,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Center(
                                child: Text(
                                  firstLetter,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              firstLetter,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                          ),
                  ),
                  if (badgeLabel.isNotEmpty)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        constraints: const BoxConstraints(minWidth: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: gap),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unseenCount > 0) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'new_jobs_count'.trParams({'count': '$unseenCount'}),
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE53935),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}
