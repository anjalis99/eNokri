import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../candidates_controller.dart';
import '../widgets/candidate_card_widget.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_back_button.dart';
import '../../../utils/scroll_helpers.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/employer_form_layout.dart';
import '../../../widgets/list_search_bar.dart';
import '../../../widgets/recruitment_components.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../localization/translation_keys.dart';

class CandidatesListScreen extends GetView<CandidatesController> {
  const CandidatesListScreen({super.key});

  static const _statusTabs = [
    {'labelKey': TKeys.allFilter, 'value': null},
    {'labelKey': TKeys.applied, 'value': 'applied'},
    {'labelKey': TKeys.shortlisted, 'value': 'shortlisted'},
    {'labelKey': TKeys.statusHired, 'value': 'hired'},
    {'labelKey': TKeys.rejected, 'value': 'rejected'},
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _statusTabs.length,
      child: Scaffold(
        appBar: employerFormAppBar(
          context,
          TKeys.candidates.tr,
          const AppBackButton(),
          centerTitle: false,
        ),
        body: RecruitmentContent(
          child: Column(
            children: [
              TabBar(
                labelColor: AppColors.secondary,
                unselectedLabelColor: AppColors.textSecondaryLight,
                indicatorColor: AppColors.secondary,
                labelStyle: AppTextStyles.buttonSmall,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                onTap: (i) {
                  controller.setStatus(_statusTabs[i]['value']);
                },
                tabs: _statusTabs
                    .map((t) => Tab(text: (t['labelKey'] as String).tr))
                    .toList(),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
                child: Text(
                  TKeys.candidatesIntro.tr,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                    height: 1.4,
                  ),
                ),
              ),
              _buildSearchBar(),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading) {
                    return ListView.separated(
                      padding: EdgeInsets.all(16.w),
                      itemCount: 5,
                      separatorBuilder: (_, __) => SizedBox(height: 12.h),
                      itemBuilder: (_, __) =>
                          ShimmerLoader(height: 100.h, borderRadius: 16),
                    );
                  }
                  if (controller.isError) {
                    return AppErrorWidget(
                      message: controller.errorMessage,
                      onRetry: controller.loadCandidates,
                    );
                  }
                  if (controller.isEmpty) {
                    return EmptyStateWidget(
                      icon: Icons.people_outline_rounded,
                      message: TKeys.noCandidatesYet.tr,
                    );
                  }
                  return _buildList();
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: ListSearchBar(
        controller: controller.searchCtrl,
        hint: TKeys.searchCandidatesHint.tr,
        onChanged: (_) => controller.loadCandidates(),
        onClear: () {
          controller.searchCtrl.clear();
          controller.loadCandidates();
        },
      ),
    );
  }

  Widget _buildList() {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (EmployerScroll.shouldLoadMore(n)) {
          controller.loadMore();
        }
        return false;
      },
      child: ListView.separated(
        key: const PageStorageKey<String>('employer_candidates'),
        physics: EmployerScroll.physics,
        cacheExtent: 700,
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
        itemCount:
            controller.candidates.length + (controller.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (ctx, i) {
          if (i >= controller.candidates.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            );
          }
          final candidate = controller.candidates[i];
          return Obx(
            () => CandidateCardWidget(
              candidate: candidate.copyWith(
                isSaved: controller.isBookmarkSaved(candidate),
              ),
              onTap: () =>
                  Get.toNamed(AppRoutes.candidateDetail, arguments: candidate),
              onStatusChange: (status) =>
                  controller.updateStatus(candidate.id, status),
              onSave: () => controller.toggleBookmark(candidate),
              bookmarkBusy: controller.isBookmarkBusy(candidate),
            ),
          );
        },
      ),
    );
  }
}
