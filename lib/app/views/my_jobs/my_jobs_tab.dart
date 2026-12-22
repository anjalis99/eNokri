import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/localization_controller.dart';
import '../../controllers/my_job_requests_controller.dart';
import '../../controllers/my_jobs_controller.dart';
import '../../data/application_model.dart';
import '../../routes/app_pages.dart';
import '../../services/app_settings_service.dart';
import '../../services/profile_gate.dart';
import '../../themes/app_colors.dart';
import '../../widgets/job_request_card.dart';
import '../../widgets/need_work_button.dart';
import '../../widgets/job_logo.dart';
import '../../../shared/card_status_row.dart';
import '../../widgets/job_status_badge.dart';

class MyJobsTab extends StatefulWidget {
  const MyJobsTab({super.key});

  @override
  State<MyJobsTab> createState() => _MyJobsTabState();
}

class _MyJobsTabState extends State<MyJobsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openJobRequestForm() async {
    final ok = await ProfileGate.ensureCanProceed(
      descriptionKey: 'complete_profile_for_job_request_desc',
    );
    if (!ok) return;
    Get.toNamed(Routes.jobRequestForm);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Get.find<AppSettingsService>();
    return ColoredBox(
      color: const Color(0xFFFAF8F5),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Obx(() {
              final accent = colors.secondaryColor.value;
              final onAccent = colors.textInverseColor.value;
              if (Get.isRegistered<LocalizationController>()) {
                Get.find<LocalizationController>().currentLanguage.value;
              }
              final tabHeight =
                  (MediaQuery.textScalerOf(context).scale(13) * 2.6 + 10)
                      .clamp(46.0, double.infinity);
              final bottomInset = MediaQuery.paddingOf(context).bottom;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(tabHeight, accent, onAccent),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        TabBarView(
                          controller: _tabController,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(bottom: bottomInset),
                              child: const _NearbyJobsPane(),
                            ),
                            _JobRequestsPane(
                              bottomPadding: bottomInset +
                                  NeedWorkButton.compactHeight +
                                  2 * _buttonInset,
                            ),
                          ],
                        ),
                        if (_tabController.index == 1)
                          PositionedDirectional(
                            start: _buttonInset,
                            end: _buttonInset,
                            bottom: bottomInset + _buttonInset,
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: NeedWorkButton(
                                onPressed: _openJobRequestForm,
                                backgroundColor: accent,
                                foregroundColor: onAccent,
                                label: 'create_job_request'.tr,
                                compact: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  static const _blue = Color(0xFF0B4F96);
  static const _buttonInset = 16.0;

  Widget _buildHeader(double tabHeight, Color accent, Color onAccent) {
    return Container(
      key: const ValueKey('my_jobs_header'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: const BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'nav_my_jobs'.tr,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'my_jobs_intro'.tr,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 12),
          _buildTabs(tabHeight, accent, onAccent),
        ],
      ),
    );
  }

  Widget _buildTabs(double tabHeight, Color accent, Color onAccent) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        indicator: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: onAccent,
        unselectedLabelColor: AppColors.textDark,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tabs: [
          for (final key in ['my_jobs_tab_nearby', 'my_jobs_tab_job_requests'])
            Tab(
              height: tabHeight,
              child: Text(key.tr, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}

// ── Nearby Jobs (applied jobs list) ───────────────────────────────────────────

class _NearbyJobsPane extends StatefulWidget {
  const _NearbyJobsPane();

  @override
  State<_NearbyJobsPane> createState() => _NearbyJobsPaneState();
}

class _NearbyJobsPaneState extends State<_NearbyJobsPane>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = Get.find<MyJobsController>();

    return Obx(() {
      if (controller.isLoading.value && controller.applications.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (controller.hasError.value && controller.applications.isEmpty) {
        return _JobsErrorState(
          message: controller.errorMessage.value,
          onRetry: controller.fetchApplications,
        );
      }
      if (controller.applications.isEmpty) {
        return _JobsPaneMessage(
          icon: Icons.work_outline_rounded,
          title: 'no_applications_yet'.tr,
          message: 'empty_no_applications_msg'.tr,
          onRefresh: controller.fetchApplications,
          action: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC2500F),
              foregroundColor: Colors.white,
              minimumSize: const Size(144, 46),
            ),
            onPressed: () {
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().changeTab(1);
              } else {
                Get.toNamed(Routes.searchJobs);
              }
            },
            child: Text('empty_find_jobs_cta'.tr),
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: controller.fetchApplications,
        child: ListView.builder(
          key: const PageStorageKey('my_jobs_nearby_list'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          itemCount: controller.applications.length,
          itemBuilder: (_, i) {
            final app = controller.applications[i];
            return _ApplicationCard(key: ValueKey(app.id), app: app, controller: controller);
          },
        ),
      );
    });
  }
}

// ── Job Requests list ─────────────────────────────────────────────────────────

class _JobRequestsPane extends StatefulWidget {
  const _JobRequestsPane({required this.bottomPadding});

  final double bottomPadding;

  @override
  State<_JobRequestsPane> createState() => _JobRequestsPaneState();
}

class _JobRequestsPaneState extends State<_JobRequestsPane>
    with AutomaticKeepAliveClientMixin {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final controller = Get.find<MyJobRequestsController>();
        controller.fetchRequests(silent: controller.requests.isNotEmpty);
      }
    });
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = Get.find<MyJobRequestsController>();

    return Obx(() {
      if (controller.isLoading.value && controller.requests.isEmpty) {
        return Padding(
          padding: EdgeInsets.only(bottom: widget.bottomPadding),
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (controller.hasError.value && controller.requests.isEmpty) {
        return _JobsErrorState(
          message: controller.errorMessage.value,
          onRetry: controller.fetchRequests,
          bottomPadding: widget.bottomPadding,
        );
      }
      if (controller.requests.isEmpty) {
        return _JobsPaneMessage(
          icon: Icons.assignment_outlined,
          title: 'no_job_requests_yet'.tr,
          message: 'job_requests_appear_here'.tr,
          onRefresh: controller.fetchRequests,
          bottomPadding: widget.bottomPadding,
        );
      }
      return RefreshIndicator(
        onRefresh: controller.fetchRequests,
        child: ListView.builder(
          key: const PageStorageKey('my_jobs_requests_list'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(top: 8, bottom: widget.bottomPadding),
          itemCount: controller.requests.length,
          itemBuilder: (_, index) {
            final request = controller.requests[index];
            return JobRequestCard(
              key: ValueKey(request.id),
              request: request,
              statusLabel: controller.statusLabelFor(request.status),
              onTap: () async {
                final refreshed = await Get.toNamed(
                  Routes.jobRequestDetail,
                  arguments: request,
                );
                if (refreshed == true) {
                  controller.fetchRequests();
                }
              },
            );
          },
        ),
      );
    });
  }
}

// ── Empty / Error ─────────────────────────────────────────────────────────────

class _JobsPaneMessage extends StatelessWidget {
  const _JobsPaneMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onRefresh,
    this.bottomPadding = 0,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final RefreshCallback? onRefresh;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + bottomPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFFEAF2FB),
                    child: Icon(icon, color: const Color(0xFF0B4F96), size: 29),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.textLabel),
                  ),
                  if (action != null) ...[const SizedBox(height: 16), action!],
                ],
              ),
            ),
          ),
        ),
      ],
    );
    final refresh = onRefresh;
    return refresh == null
        ? scroll
        : RefreshIndicator(onRefresh: refresh, child: scroll);
  }
}

class _JobsErrorState extends StatelessWidget {
  const _JobsErrorState({
    required this.message,
    required this.onRetry,
    this.bottomPadding = 0,
  });

  final String message;
  final VoidCallback onRetry;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => _JobsPaneMessage(
    icon: Icons.error_outline,
    title: 'something_went_wrong'.tr,
    message: message,
    bottomPadding: bottomPadding,
    action: OutlinedButton(onPressed: onRetry, child: Text('retry'.tr)),
  );
}

// ── Application card ──────────────────────────────────────────────────────────

class _ApplicationCard extends StatefulWidget {
  const _ApplicationCard({super.key, required this.app, required this.controller});

  final ApplicationModel app;
  final MyJobsController controller;

  @override
  State<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends State<_ApplicationCard> {
  Future<HiredJobDetails?>? _details;

  @override
  void initState() {
    super.initState();
    _loadMissingDetails();
  }

  @override
  void didUpdateWidget(covariant _ApplicationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) _loadMissingDetails();
  }

  void _loadMissingDetails() {
    final app = widget.app;
    _details = app.status == 'hired' &&
            (app.employerMobile == null || app.job.location.isEmpty)
        ? widget.controller.loadHiredJobDetails(app)
        : null;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<HiredJobDetails?>(
    key: ObjectKey(widget.app),
    future: _details,
    builder: (context, snapshot) => _buildCard(
      snapshot.data,
      loadingDetails: snapshot.connectionState == ConnectionState.waiting,
    ),
  );

  Widget _buildCard(HiredJobDetails? details, {required bool loadingDetails}) {
    final app = widget.app;
    final mobile = app.employerMobile ?? details?.mobile;
    final location = app.job.location.isNotEmpty ? app.job.location : details?.location ?? '';
    return _MyJobsListCard(
      title: app.jobTitle.isNotEmpty
          ? app.jobTitle
          : (app.job.title.isNotEmpty ? app.job.title : 'not_provided'.tr),
      subtitle: app.job.employer.isNotEmpty
          ? app.job.employer
          : app.employerName,
      status: app.status,
      statusLabel: app.statusLabel,
      onTap: () => Get.toNamed(Routes.myJobDetail, arguments: app),
      details: [
      if (location.isNotEmpty)
        _JobRequestMeta(icon: Icons.location_on_outlined, text: location),
      if (app.job.salaryDisplay.isNotEmpty)
        _JobRequestMeta(icon: Icons.payments_outlined, text: app.job.salaryDisplay),
      if (app.job.jobType.isNotEmpty)
        _JobRequestMeta(icon: Icons.work_outline, text: app.job.jobType),
      if (app.appliedAtDisplay.isNotEmpty || app.appliedAt.isNotEmpty)
        _JobRequestMeta(
          icon: Icons.schedule_outlined,
          text: '${'applied_on'.tr} ${app.appliedAtDisplay.isNotEmpty ? app.appliedAtDisplay : app.appliedAt}',
        ),
      if (app.status == 'hired') ...[
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.phone_outlined, size: 16, color: AppColors.textGray),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('employer_mobile_number'.tr,
                      style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
                  if (mobile != null || !loadingDetails)
                    Text(
                      mobile ?? 'employer_mobile_unavailable'.tr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: SizedBox.square(
                        dimension: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
      ],
    );
  }
}

class _MyJobsListCard extends StatelessWidget {
  const _MyJobsListCard({
    required this.title,
    required this.status,
    required this.statusLabel,
    required this.onTap,
    required this.details,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final String status;
  final String statusLabel;
  final VoidCallback onTap;
  final List<Widget> details;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: Colors.white,
        elevation: 1,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(builder: (context, constraints) {
                  final content = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                          height: 1.25,
                        ),
                      ),
                      if (subtitle case final String name when name.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.textGray),
                        ),
                      ],
                    ],
                  );
                  final badge = JobStatusBadge(
                    status: status,
                    label: statusLabel,
                  );
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const JobLogo(size: 42),
                      const SizedBox(width: 10),
                      Expanded(
                        child: constraints.maxWidth < 290 ||
                                MediaQuery.textScalerOf(context).scale(1) > 1.3
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [content, const SizedBox(height: 8), badge],
                              )
                            : CardStatusRow(
                                content: content,
                                status: badge,
                                sizeStatusToContent: true,
                              ),
                      ),
                    ],
                  );
                }),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...details,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JobRequestMeta extends StatelessWidget {
  const _JobRequestMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textGray),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ),
        ],
      ),
    );
  }
}
