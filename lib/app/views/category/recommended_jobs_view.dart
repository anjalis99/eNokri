import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/recommended_jobs_controller.dart';
import '../../services/app_settings_service.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/seeker_scroll.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/job_list_skeleton.dart';
import '../../widgets/recommended_job_card.dart';

class RecommendedJobsView extends GetView<RecommendedJobsController> {
  const RecommendedJobsView({super.key});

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
                  child: Column(
                    children: [
                      Text(
                        'recommended_for_you'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      Obx(() {
                        final name = controller.basedOn.value.trim();
                        if (name.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'recommended_similar_to'.trParams({'name': name}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(width: 56),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Obx(
                () => RefreshIndicator(
                  color: primary.value,
                  onRefresh: controller.fetch,
                  child: _buildBody(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (controller.isLoading.value) {
      return const JobListSkeleton();
    }
    final topGap = SizedBox(height: MediaQuery.of(context).size.height * 0.12);
    if (controller.hasError.value) {
      final msg = controller.errorMessage.value;
      return ListView(
        physics: SeekerScroll.physics,
        children: [
          topGap,
          EmptyStateView(
            icon: Icons.error_outline,
            title: 'something_went_wrong'.tr,
            message: msg,
            buttonLabel: 'retry'.tr,
            onButtonPressed: controller.fetch,
          ),
        ],
      );
    }
    if (controller.jobs.isEmpty) {
      return ListView(
        physics: SeekerScroll.physics,
        children: [
          topGap,
          EmptyStateView(
            icon: Icons.work_outline_rounded,
            title: 'recommended_empty_title'.tr,
            message: 'check_back_later'.tr,
            buttonLabel: 'retry'.tr,
            onButtonPressed: controller.fetch,
          ),
        ],
      );
    }
    final jobs = controller.jobs;
    return ListView.separated(
      physics: SeekerScroll.physics,
      cacheExtent: 480,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: jobs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, i) => RecommendedJobCard(
        job: jobs[i],
        onTap: () => controller.onJobTap(jobs[i]),
      ),
    );
  }
}
