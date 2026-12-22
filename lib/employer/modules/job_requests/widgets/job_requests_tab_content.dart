import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../localization/translation_keys.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/list_search.dart';
import '../../../utils/scroll_helpers.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/list_search_bar.dart';
import '../../../widgets/shimmer_loader.dart';
import '../job_requests_controller.dart';
import 'job_request_card_widget.dart';

class JobRequestsTabContent extends StatefulWidget {
  final String query;
  const JobRequestsTabContent({super.key, this.query = ''});

  @override
  State<JobRequestsTabContent> createState() => _JobRequestsTabContentState();
}

class _JobRequestsTabContentState extends State<JobRequestsTabContent> {
  late final JobRequestsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<JobRequestsController>()
        ? Get.find<JobRequestsController>()
        : Get.put(JobRequestsController(), permanent: false);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await controller.ensureLoaded();
      _loadAllForSearch();
    });
  }

  @override
  void didUpdateWidget(covariant JobRequestsTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) _loadAllForSearch();
  }

  void _loadAllForSearch() {
    if (!mounted || widget.query.isEmpty) return;
    ListSearch.loadAllPages(
      hasMore: () => controller.hasMore,
      isBusy: () =>
          controller.isLoading ||
          controller.isLoadingMore ||
          controller.isRefreshing,
      loadMore: controller.loadMore,
      stillSearching: () => mounted && widget.query.isNotEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading) {
        return ListView.separated(
          primary: false,
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
          itemCount: 4,
          separatorBuilder: (_, __) => SizedBox(height: 12.h),
          itemBuilder: (_, __) =>
              ShimmerLoader(height: 160, borderRadius: 12),
        );
      }
      if (controller.isError) {
        return AppErrorWidget(
          message: controller.errorMessage,
          onRetry: controller.loadRequests,
        );
      }
      if (controller.isEmpty || controller.requests.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.waving_hand_outlined,
          title: TKeys.jobRequests.tr,
          message: TKeys.jobRequestsSubtitle.tr,
        );
      }
      final searching = widget.query.isNotEmpty;
      final items = searching
          ? controller.requests
              .where((r) => ListSearch.request(r, widget.query))
              .toList()
          : controller.requests.toList();
      if (searching && items.isEmpty) {
        return SearchNoResults(
          searchingMore: controller.hasMore || controller.isLoadingMore,
        );
      }
      final showLoader = controller.isLoadingMore;
      final header = searching ? 1 : 0;
      final showLoadMore = controller.hasMore && !showLoader && !searching;
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await controller.onRefresh();
          if (mounted) _loadAllForSearch();
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (EmployerScroll.shouldLoadMore(n)) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.separated(
            key: const PageStorageKey<String>('employer_job_requests'),
            primary: false,
            physics: EmployerScroll.physics,
            cacheExtent: 700,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 32.h),
            itemCount: header +
                items.length +
                (showLoader ? 1 : 0) +
                (showLoadMore ? 1 : 0),
            separatorBuilder: (_, i) =>
                SizedBox(height: i < header ? 0 : 12.h),
            itemBuilder: (_, index) {
              if (index < header) {
                return SearchResultsLabel(count: items.length);
              }
              final i = index - header;
              if (i >= items.length) {
                if (showLoader) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                return EmployerLoadMoreButton(onPressed: controller.loadMore);
              }
              final item = items[i];
              return GestureDetector(
                onTap: () async {
                  await Get.toNamed(
                    AppRoutes.jobRequestDetail,
                    arguments: {
                      'id': item.id,
                      'preview': item,
                    },
                  );
                  await controller.loadRequests(
                    refresh: true,
                    showLoading: false,
                  );
                  if (mounted) _loadAllForSearch();
                },
                child: JobRequestCardWidget(request: item),
              );
            },
          ),
        ),
      );
    });
  }
}
