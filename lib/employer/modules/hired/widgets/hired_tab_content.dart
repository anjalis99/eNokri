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
import '../hired_controller.dart';
import 'hired_card_widget.dart';

class HiredTabContent extends StatefulWidget {
  final String query;
  const HiredTabContent({super.key, this.query = ''});

  @override
  State<HiredTabContent> createState() => _HiredTabContentState();
}

class _HiredTabContentState extends State<HiredTabContent> {
  late final HiredController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<HiredController>()
        ? Get.find<HiredController>()
        : Get.put(HiredController(), permanent: false);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await controller.ensureLoaded();
      _loadAllForSearch();
    });
  }

  @override
  void didUpdateWidget(covariant HiredTabContent oldWidget) {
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
          onRetry: controller.loadHired,
        );
      }
      if (controller.isEmpty || controller.items.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.badge_outlined,
          title: TKeys.hiredCandidates.tr,
          message: TKeys.hiredCandidatesSubtitle.tr,
        );
      }
      final searching = widget.query.isNotEmpty;
      final items = searching
          ? controller.items
              .where((h) => ListSearch.hired(h, widget.query))
              .toList()
          : controller.items.toList();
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
          _loadAllForSearch();
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (EmployerScroll.shouldLoadMore(n)) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.separated(
            key: const PageStorageKey<String>('employer_hired'),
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
                    AppRoutes.hiredDetail,
                    arguments: {
                      'id': item.id,
                      'preview': item,
                    },
                  );
                  await controller.loadHired(
                    refresh: true,
                    showLoading: false,
                  );
                  _loadAllForSearch();
                },
                child: HiredCardWidget(item: item),
              );
            },
          ),
        ),
      );
    });
  }
}
