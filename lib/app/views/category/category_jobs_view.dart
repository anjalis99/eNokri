import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/category_jobs_controller.dart';
import '../../widgets/empty_state_view.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/seeker_scroll.dart';
import '../../widgets/browse_job_card.dart';
import '../../widgets/job_list_skeleton.dart';
import '../../widgets/recommended_job_card.dart';
import '../../widgets/recommended_jobs_section.dart';
import '../../services/app_settings_service.dart';

class CategoryJobsView extends GetView<CategoryJobsController> {
  const CategoryJobsView({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Get.find<AppSettingsService>().primaryColor;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(16),
                  icon: const Icon(
                    Icons.chevron_left,
                    color: AppColors.textDark,
                    size: 28,
                  ),
                  onPressed: AppUtils.safeBack,
                ),
                Expanded(
                  child: Center(
                    child: Obx(
                      () => Text(
                        controller.pageTitle.value,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                Obx(() {
                  final allJobs = controller.isAllJobs.value;
                  if (!allJobs && !controller.isCategoryBrowse) {
                    return const SizedBox(width: 56);
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Search stays All Jobs only.
                        if (allJobs)
                        Obx(() {
                          final active =
                              controller.searchText.value.trim().isNotEmpty ||
                                  controller.cityText.value.trim().isNotEmpty;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              InkWell(
                                onTap: controller.toggleSearch,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  height: 40,
                                  width: 40,
                                  decoration: BoxDecoration(
                                    color: controller.isSearchOpen.value
                                        ? primary.value
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: controller.isSearchOpen.value
                                          ? primary.value
                                          : const Color(0xFFE0E0E0),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.search,
                                    size: 20,
                                    color: controller.isSearchOpen.value
                                        ? Colors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                              ),
                              if (active)
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.orange,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }),
                        if (allJobs) const SizedBox(width: 8),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Obx(
                              () => InkWell(
                                onTap: controller.openFilterSheet,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  height: 40,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primary.value,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.tune,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'filter'.tr,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (controller.hasActiveFilters.value)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.orange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),

            // Subcategory chips — parent list uses parent_category_id;
            // selecting a chip switches to subcategory_id only.
            Obx(() {
              if (!controller.showSubcategoryChips) {
                return const SizedBox.shrink();
              }
              final selected = controller.selectedSubcategoryId.value;
              return SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: SeekerScroll.horizontalPhysics,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('filter_all'.tr),
                        selected: selected == null,
                        onSelected: (_) =>
                            controller.selectSubcategoryFilter(null),
                        selectedColor: primary.value,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected == null
                              ? Colors.white
                              : AppColors.textDark,
                        ),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected == null
                              ? primary.value
                              : const Color(0xFFE0E0E0),
                        ),
                        showCheckmark: false,
                      ),
                    ),
                    ...controller.subcategories.map((sub) {
                      final isSelected = selected == sub.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(sub.name),
                          selected: isSelected,
                          onSelected: (_) =>
                              controller.selectSubcategoryFilter(sub.id),
                          selectedColor: primary.value,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textDark,
                          ),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? primary.value
                                : const Color(0xFFE0E0E0),
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),

            Obx(() {
              if (!controller.isAllJobs.value ||
                  !controller.isSearchOpen.value) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  children: [
                    _SearchInput(
                      controller: controller.searchCtrl,
                      focusNode: controller.searchFocusNode,
                      icon: Icons.work_outline_rounded,
                      hint: 'search_post_hint'.tr,
                      text: controller.searchText,
                      onClear: controller.clearSearch,
                      onSubmitted: controller.submitSearch,
                    ),
                    const SizedBox(height: 8),
                    _SearchInput(
                      controller: controller.cityCtrl,
                      icon: Icons.location_on_outlined,
                      hint: 'search_city_field_hint'.tr,
                      text: controller.cityText,
                      onClear: controller.clearCity,
                      onSubmitted: controller.submitSearch,
                    ),
                  ],
                ),
              );
            }),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Obx(() {
                final query = controller.activeQuery.value.trim();
                return Text(
                  query.isNotEmpty ? query : 'available_positions'.tr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                );
              }),
            ),

            Expanded(
              child: RefreshIndicator(
                color: primary.value,
                onRefresh: () => controller.fetchJobs(refresh: true),
                child: Obx(() {
                if (controller.isLoading.value && controller.jobs.isEmpty) {
                  return const JobListSkeleton();
                }
                if (controller.hasError.value && controller.jobs.isEmpty) {
                  return ListView(
                    physics: SeekerScroll.physics,
                    children: [
                      SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 48,
                                color: AppColors.textGray,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'something_went_wrong'.tr,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textGray,
                                ),
                              ),
                              Obx(() {
                                final msg = controller.errorMessage.value;
                                if (msg.isEmpty) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    msg,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGray,
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 16),
                              TextButton(
                                onPressed: () =>
                                    controller.fetchJobs(refresh: true),
                                child: Text('retry'.tr),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }
                if (controller.showRecommendedInsteadOfEmpty &&
                    !controller.hasMore.value) {
                  return _RecommendedEmptyList(
                    controller: controller,
                    accent: primary.value,
                  );
                }
                if (controller.jobs.isEmpty) {
                  final searching =
                      controller.activeQuery.value.trim().isNotEmpty;
                  return ListView(
                    physics: SeekerScroll.physics,
                    children: [
                      SizedBox(height: MediaQuery.of(context).size.height * 0.12),
                      if (searching)
                        EmptyStateView(
                          icon: Icons.search_off_outlined,
                          title: 'no_results_found'.tr,
                          message: 'check_back_later'.tr,
                        )
                      else
                        EmptyStateView(
                          icon: Icons.work_outline_rounded,
                          title: 'empty_no_jobs_nearby_title'.tr,
                          message: 'check_back_later'.tr,
                          buttonLabel: 'retry'.tr,
                          onButtonPressed: () =>
                              controller.fetchJobs(refresh: true),
                        ),
                      _LoadMoreFooter(controller: controller),
                    ],
                  );
                }
                final sectionIndex = controller.recommendedSectionIndex;
                final listCount =
                    controller.jobs.length + (sectionIndex != null ? 1 : 0);
                return NotificationListener<ScrollNotification>(
                  onNotification: controller.onScrollNotification,
                  child: ListView.separated(
                  controller: controller.scrollController,
                  physics: SeekerScroll.physics,
                  cacheExtent: 480,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: listCount + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) {
                    if (sectionIndex != null && i == sectionIndex) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: RecommendedJobsSection(
                          jobs: controller.recommendedJobs,
                          basedOn:
                              controller.recommendedMeta.value?.basedOn ?? '',
                          showSeeAll: controller.canSeeAllRecommended,
                          onSeeAll: controller.openSeeAllRecommended,
                          onJobTap: controller.onRecommendedTap,
                          accent: primary.value,
                        ),
                      );
                    }
                    if (i >= listCount) {
                      return _LoadMoreFooter(controller: controller);
                    }
                    final jobIndex = (sectionIndex != null && i > sectionIndex)
                        ? i - 1
                        : i;
                    return RepaintBoundary(
                      child: BrowseJobCard(job: controller.jobs[jobIndex]),
                    );
                  },
                ),
                );
              }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final IconData icon;
  final String hint;
  final RxString text;
  final VoidCallback onClear;
  final VoidCallback onSubmitted;

  const _SearchInput({
    required this.controller,
    this.focusNode,
    required this.icon,
    required this.hint,
    required this.text,
    required this.onClear,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(icon, size: 18, color: AppColors.textGray),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.search,
              textAlignVertical: TextAlignVertical.center,
              onSubmitted: (_) {
                onSubmitted();
                FocusScope.of(context).unfocus();
              },
              style: const TextStyle(
                fontSize: 14,
                height: 1.2,
                color: AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 13,
                  height: 1.2,
                ),
                filled: true,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          Obx(() {
            if (text.value.isEmpty) return const SizedBox(width: 8);
            return IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 18, color: AppColors.textGray),
            );
          }),
        ],
      ),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  final CategoryJobsController controller;

  const _LoadMoreFooter({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingMore.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      }
      if (!controller.hasMore.value) {
        return const SizedBox(height: 8);
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: OutlinedButton(
            onPressed: controller.loadMore,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textDark,
              side: const BorderSide(color: Color(0xFFE0E0E0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: Text(
              'load_more'.tr,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// Main list empty: "no jobs in this category" + vertical recommendations.
class _RecommendedEmptyList extends StatelessWidget {
  final CategoryJobsController controller;
  final Color accent;

  const _RecommendedEmptyList({
    required this.controller,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final recs = controller.recommendedJobs;
    return ListView.separated(
      physics: SeekerScroll.physics,
      cacheExtent: 480,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: recs.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.work_off_outlined,
                      size: 22,
                      color: AppColors.textGray,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'no_jobs_in_category_yet'.tr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              RecommendedSectionHeader(
                title: 'similar_jobs_you_can_apply'.tr,
                showSeeAll: controller.canSeeAllRecommended,
                onSeeAll: controller.openSeeAllRecommended,
                accent: accent,
              ),
            ],
          );
        }
        final job = recs[i - 1];
        return RecommendedJobCard(
          job: job,
          onTap: () => controller.onRecommendedTap(job),
        );
      },
    );
  }
}

