import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../jobs_controller.dart';
import '../../job_requests/job_requests_controller.dart';
import '../../job_requests/widgets/job_requests_tab_content.dart';
import '../../hired/hired_controller.dart';
import '../../hired/widgets/hired_tab_content.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/common_dialog.dart';
import '../../../widgets/empty_state_widget.dart';
import '../../../widgets/shimmer_loader.dart';
import '../../../../shared/card_status_row.dart';
import '../../../localization/translation_keys.dart';
import '../../../models/job_model.dart';
import '../../../utils/list_search.dart';
import '../../../utils/scroll_helpers.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../../widgets/list_search_bar.dart';
import '../../main/main_controller.dart';

const _jobsTabTitles = [
  TKeys.activeJobs,
  TKeys.inactiveJobs,
  TKeys.jobRequests,
  TKeys.hiredCandidates,
  TKeys.draftJobs,
];

const _jobStatusTabs = {
  0: 'active',
  1: 'inactive',
  JobsController.draftSubTab: 'draft',
};

// ─── My Jobs Screen ───────────────────────────────────────────────────────

class JobsListScreen extends StatefulWidget {
  const JobsListScreen({super.key});

  @override
  State<JobsListScreen> createState() => _JobsListScreenState();
}

class _JobsListScreenState extends State<JobsListScreen> {
  int _tabIndex = 0;
  Worker? _tabWorker;
  Worker? _jumpWorker;

  final _searchCtrl = TextEditingController();
  final _queries = List<String>.filled(_jobsTabTitles.length, '');
  final _listVersions = List<int>.filled(_jobsTabTitles.length, 0);
  Timer? _searchDebounce;

  String get _query => _queries[_tabIndex];

  @override
  void initState() {
    super.initState();
    final controller = Get.find<JobsController>();
    if (controller.pendingJobsSubTab == null) {
      controller.setStatus('active');
    } else {
      _consumePendingSubTab(controller);
    }
    _jumpWorker = ever(controller.subTabJumpToken, (_) {
      _consumePendingSubTab(controller);
    });
    if (Get.isRegistered<MainController>()) {
      _tabWorker = ever(Get.find<MainController>().selectedIndexRx, (idx) {
        if (idx == 1) _consumePendingSubTab(Get.find<JobsController>());
      });
    }
  }

  @override
  void dispose() {
    _tabWorker?.dispose();
    _jumpWorker?.dispose();
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _searchHint {
    switch (_tabIndex) {
      case 1:
        return TKeys.searchInactiveJobsHint.tr;
      case 2:
        return TKeys.searchJobRequestsHint.tr;
      case 3:
        return TKeys.searchHiredHint.tr;
      case JobsController.draftSubTab:
        return TKeys.searchDraftJobsHint.tr;
      default:
        return TKeys.searchActiveJobsHint.tr;
    }
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _applyQuery(text);
    });
  }

  void _applyQuery(String text) {
    final q = text.trim();
    if (q == _query) return;
    setState(() => _queries[_tabIndex] = q);
    _loadAllJobsForSearch();
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchCtrl.clear();
    _applyQuery('');
  }

  void _loadAllJobsForSearch() {
    final tab = _tabIndex;
    if (!_jobStatusTabs.containsKey(tab) || _queries[tab].isEmpty) return;
    final controller = Get.find<JobsController>();
    ListSearch.loadAllPages(
      hasMore: () => controller.hasMore,
      isBusy: () =>
          controller.isLoading ||
          controller.isLoadingMore ||
          controller.isRefreshing,
      loadMore: controller.loadMore,
      stillSearching: () =>
          mounted && _tabIndex == tab && _queries[tab].isNotEmpty,
    );
  }

  void _consumePendingSubTab(JobsController controller) {
    final pending = controller.pendingJobsSubTab;
    if (pending == null) return;
    final resetSearch = controller.resetSearchOnSubTabJump;
    controller.pendingJobsSubTab = null;
    controller.resetSearchOnSubTabJump = false;
    _switchTab(pending, controller, resetSearch: resetSearch);
  }

  void _switchTab(
    int index,
    JobsController controller, {
    bool resetSearch = false,
  }) {
    if (_tabIndex != index || resetSearch) {
      _searchDebounce?.cancel();
      final pending = _searchCtrl.text.trim();
      setState(() {
        _queries[_tabIndex] = pending;
        _tabIndex = index;
        if (resetSearch) {
          _queries[index] = '';
          _listVersions[index]++;
        }
      });
      _searchCtrl.value = TextEditingValue(
        text: _queries[index],
        selection: TextSelection.collapsed(offset: _queries[index].length),
      );
    }
    if (resetSearch) return; // The save flow already selected and refreshed it.
    final status = _jobStatusTabs[index];
    if (status != null) {
      controller.setStatus(status);
    } else if (index == 2 && Get.isRegistered<JobRequestsController>()) {
      Get.find<JobRequestsController>().loadRequests(
        refresh: true,
        showLoading: false,
      );
    } else if (index == 3) {
      final hired = Get.isRegistered<HiredController>()
          ? Get.find<HiredController>()
          : Get.put(HiredController());
      hired.loadHired(refresh: true, showLoading: false);
    }
    _loadAllJobsForSearch();
  }

  Widget _refreshableEmpty(JobsController controller, Widget child) {
    return RefreshIndicator(
      onRefresh: controller.loadJobs,
      child: CustomScrollView(
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
      ),
    );
  }

  Widget _buildTabBody(JobsController controller) {
    if (_tabIndex == 2) return JobRequestsTabContent(query: _query);
    if (_tabIndex == 3) return HiredTabContent(query: _query);
    final query = _query;
    return Obx(() {
      if (controller.isLoading && controller.jobs.isEmpty) {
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
          onRetry: controller.loadJobs,
        );
      }
      if (controller.jobs.isEmpty && !controller.hasMore) {
        return _refreshableEmpty(
          controller,
          EmptyStateWidget(
            icon: Icons.work_outline_rounded,
            title: _tabIndex == 0 ? TKeys.emptyNoJobsPostedTitle.tr : null,
            message: switch (_tabIndex) {
              0 => TKeys.emptyNoJobsPostedMsg.tr,
              JobsController.draftSubTab => TKeys.noDraftJobsYet.tr,
              _ => TKeys.noInactiveJobsYet.tr,
            },
            buttonLabel: _tabIndex == 0 ? TKeys.postJobCta.tr : null,
            onButtonPressed:
                _tabIndex == 0 ? () => Get.toNamed(AppRoutes.createJob) : null,
          ),
        );
      }
      final searching = query.isNotEmpty;
      final jobs = searching
          ? controller.jobs.where((j) => ListSearch.job(j, query)).toList()
          : controller.jobs.toList();
      if (searching && jobs.isEmpty) {
        return _refreshableEmpty(
          controller,
          SearchNoResults(
            searchingMore: controller.hasMore || controller.isLoadingMore,
          ),
        );
      }
      final header = searching ? 1 : 0;
      final showLoadMore =
          controller.hasMore && !controller.isLoadingMore && !searching;
      return RefreshIndicator(
        onRefresh: controller.loadJobs,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (EmployerScroll.shouldLoadMore(n)) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.separated(
            key: PageStorageKey<String>(
              'employer_jobs_${_tabIndex}_${_listVersions[_tabIndex]}',
            ),
            primary: false,
            physics: AlwaysScrollableScrollPhysics(parent: EmployerScroll.physics),
            cacheExtent: 700,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 32.h),
            itemCount: header +
                jobs.length +
                (controller.isLoadingMore ? 1 : 0) +
                (showLoadMore ? 1 : 0),
            separatorBuilder: (_, i) => SizedBox(height: i < header ? 0 : 12.h),
            itemBuilder: (_, index) {
              if (index < header) return SearchResultsLabel(count: jobs.length);
              final i = index - header;
              if (i >= jobs.length) {
                if (controller.isLoadingMore) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                return EmployerLoadMoreButton(onPressed: controller.loadMore);
              }
              final job = jobs[i];
              return _MyJobCard(
                job: job,
                controller: controller,
                onOpenDetail: () => Get.toNamed(
                  AppRoutes.jobDetail,
                  arguments: {
                    'jobId': job.id,
                    'preview': job.toDetailPreview(),
                  },
                ),
              );
            },
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<JobsController>();
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: AppSizes.appBarHeight,
        title: Text(
          _jobsTabTitles[_tabIndex].tr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.heading4.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        actions: [
          IconButton(
            icon: Icon(
              Icons.add_rounded,
              size: AppSizes.navIconSize + 2,
              color: AppColors.primary,
            ),
            onPressed: () => Get.toNamed(AppRoutes.createJob),
          ),
        ],
      ),
      body: Column(
        children: [
          // Toggle tabs
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 10.h),
            child: _ToggleTabs(
              selected: _tabIndex,
              onSwitch: (i) => _switchTab(i, controller),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
            child: ListSearchBar(
              controller: _searchCtrl,
              hint: _searchHint,
              onChanged: _onSearchChanged,
              onClear: _clearSearch,
            ),
          ),
          // Job list / Job Requests / Hired
          Expanded(child: _buildTabBody(controller)),
        ],
      ),
    );
  }
}

// ─── Toggle tabs (single row, horizontal scroll, full label) ──────────────

class _ToggleTabs extends StatefulWidget {
  final int selected;
  final void Function(int) onSwitch;

  const _ToggleTabs({required this.selected, required this.onSwitch});

  @override
  State<_ToggleTabs> createState() => _ToggleTabsState();
}

class _ToggleTabsState extends State<_ToggleTabs> {
  final _scrollController = ScrollController();
  final _tabKeys = List.generate(_jobsTabTitles.length, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
  }

  @override
  void didUpdateWidget(covariant _ToggleTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected() {
    if (!mounted) return;
    final ctx = _tabKeys[widget.selected].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _onSwitch(int index) {
    widget.onSwitch(index);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50.h,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(30.r),
        border: Border.all(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.hardEdge,
      child: ListView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: EmployerScroll.horizontalPhysics,
        padding: EdgeInsets.fromLTRB(4.w, 4.h, 16.w, 4.h),
        children: [
          _Tab(
            key: _tabKeys[0],
            label: _jobsTabTitles[0].tr,
            selected: widget.selected == 0,
            selectedColor: AppColors.secondary,
            onTap: () => _onSwitch(0),
          ),
          _Tab(
            key: _tabKeys[1],
            label: _jobsTabTitles[1].tr,
            selected: widget.selected == 1,
            selectedColor: AppColors.primary,
            onTap: () => _onSwitch(1),
          ),
          _Tab(
            key: _tabKeys[JobsController.draftSubTab],
            label: TKeys.draftJobs.tr,
            selected: widget.selected == JobsController.draftSubTab,
            selectedColor: AppColors.primary,
            onTap: () => _onSwitch(JobsController.draftSubTab),
          ),
          _Tab(
            key: _tabKeys[2],
            label: _jobsTabTitles[2].tr,
            selected: widget.selected == 2,
            selectedColor: AppColors.info,
            onTap: () => _onSwitch(2),
          ),
          _Tab(
            key: _tabKeys[3],
            label: _jobsTabTitles[3].tr,
            selected: widget.selected == 3,
            selectedColor: AppColors.success,
            onTap: () => _onSwitch(3),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _Tab({
    super.key,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: 6.w),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 42.h,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            decoration: BoxDecoration(
              color: selected ? selectedColor : Colors.transparent,
              borderRadius: BorderRadius.circular(26.r),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: selectedColor.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMedium.copyWith(
                color: selected ? Colors.white : AppColors.textPrimaryLight,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13.sp,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── My Job Card ──────────────────────────────────────────────────────────

class _MyJobCard extends StatelessWidget {
  final JobModel job;
  final JobsController controller;
  final VoidCallback onOpenDetail;

  const _MyJobCard({
    required this.job,
    required this.controller,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = job.isActive;
    final canToggle = job.canToggleActiveStatus;
    final isClosed = job.isPermanentlyClosed;
    final statusText = JobModel.postingStatusLabel(job.postingStatus);
    final statusColor = isClosed
        ? AppColors.error
        : (isActive ? AppColors.activeStatus : AppColors.inactiveStatus);
    final categoryLabel = (job.categoryTag ?? job.category ?? '').isNotEmpty
        ? (job.categoryTag ?? job.category)!.toUpperCase()
        : null;
    final locationText =
        job.locationDisplay ?? job.location ?? '';
    final dateText = job.displayDate ??
        (job.createdAt != null ? _formatDate(job.createdAt!) : '');
    final appliedText = job.appliedDisplay;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Content tap → detail. Actions are outside so edit works.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenDetail,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardStatusRow(
                  content: categoryLabel == null
                      ? const SizedBox.shrink()
                      : Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Text(
                          categoryLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textSecondaryLight,
                            fontSize: 10.sp,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                  status: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _JobLogo(
                      companyLogo: job.companyLogo,
                      companyName: job.companyName,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          JobTitleWithPipelineCounts.fromJob(
                            job,
                            shortlistState: controller.shortlists,
                            title: Text(
                              job.title,
                              style: AppTextStyles.labelLarge
                                  .copyWith(fontWeight: FontWeight.w600),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if ((job.companyName ?? '').isNotEmpty) ...[
                            SizedBox(height: 2.h),
                            Text(
                              job.companyName!,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondaryLight,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                if (dateText.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12.sp,
                        color: AppColors.textHintLight,
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          dateText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.textHintLight),
                        ),
                      ),
                    ],
                  ),
                if (dateText.isNotEmpty) SizedBox(height: 4.h),
                if (locationText.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 13.sp,
                        color: AppColors.textHintLight,
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(
                          locationText,
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.textHintLight),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Divider(height: 1, color: AppColors.borderLight),
          SizedBox(height: 8.h),
          Row(
            children: [
              _ActionIcon(
                icon: Icons.edit_outlined,
                tooltip: TKeys.editJob.tr,
                onTap: () => Get.toNamed(
                  AppRoutes.editJob,
                  arguments: job,
                ),
              ),
              SizedBox(width: 8.w),
              _ActionIcon(
                icon: Icons.copy_outlined,
                tooltip: TKeys.duplicateJob.tr,
                onTap: () => _confirmDuplicate(job.id),
              ),
              SizedBox(width: 8.w),
              if (canToggle) ...[
                GestureDetector(
                  onTap: () => controller.changeStatus(job.id, !isActive),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              TKeys.jobToggleHint.tr,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? AppColors.activeStatus
                                    : AppColors.inactiveStatus,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              statusText,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 9.sp,
                                color: isActive
                                    ? AppColors.activeStatus
                                    : AppColors.inactiveStatus,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 8.w),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 42.w,
                          height: 24.h,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.activeStatus
                                : AppColors.inactiveStatus,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          padding: EdgeInsets.all(2.w),
                          alignment: isActive
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 20.w,
                            height: 20.w,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
              ],
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 16.sp,
                      color: AppColors.textSecondaryLight,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        appliedText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.textSecondaryLight),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDuplicate(String jobId) async {
    final confirmed = await AppCommonDialog.show(
      title: TKeys.duplicateJob.tr,
      message: TKeys.confirmDuplicateJob.tr,
      confirmLabel: TKeys.yesDuplicate.tr,
    );
    if (confirmed == true) controller.duplicateJob(jobId);
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

// ─── Helpers ───────────────────────────────────────────────────────────────

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _ActionIcon({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Padding(
          padding: EdgeInsets.all(8.w),
          child: Icon(
            icon,
            size: 20.sp,
            color: AppColors.textSecondaryLight,
          ),
        ),
      ),
    );
    if (tooltip == null || tooltip!.isEmpty) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _JobLogo extends StatelessWidget {
  final String? companyLogo;
  final String? companyName;
  const _JobLogo({this.companyLogo, this.companyName});

  @override
  Widget build(BuildContext context) {
    final initial =
        (companyName?.isNotEmpty == true ? companyName![0] : 'C').toUpperCase();
    final fallback = Container(
      width: 46.w,
      height: 46.w,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B61FF), Color(0xFF3B8BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10.r),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
            color: Colors.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.w700),
      ),
    );

    if (companyLogo == null || companyLogo!.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: CachedNetworkImage(
        imageUrl: companyLogo!,
        width: 46.w,
        height: 46.w,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      ),
    );
  }
}



