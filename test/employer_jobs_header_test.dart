import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/localization/hi_IN.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/modules/hired/hired_controller.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_requests_controller.dart';
import 'package:ohoenokri/employer/modules/jobs/jobs_controller.dart';
import 'package:ohoenokri/employer/modules/jobs/screens/jobs_list_screen.dart';

class _Jobs extends JobsController {
  _Jobs({List<JobModel>? items})
    : _items =
          items ??
          List.generate(
            8,
            (index) =>
                JobModel(id: '$index', companyId: '1', title: 'Job $index'),
          );

  final List<JobModel> _items;
  (String, bool)? toggled;
  String? duplicated;

  @override
  List<JobModel> get jobs => _items;

  @override
  bool get hasMore => false;

  @override
  Future<void> loadMore() async {}

  @override
  Future<void> changeStatus(String jobId, bool makeActive) async {
    toggled = (jobId, makeActive);
  }

  @override
  Future<void> duplicateJob(String jobId) async {
    duplicated = jobId;
  }

  @override
  Future<void> loadJobs({
    bool refresh = true,
    bool showLoading = true,
    bool afterSave = false,
    JobModel? createdJob,
    String? savedJobId,
  }) async {
    setEmpty();
  }
}

class _Requests extends JobRequestsController {
  @override
  Future<void> loadRequests({
    bool refresh = true,
    bool showLoading = true,
  }) async {
    setEmpty();
  }
}

class _Hired extends HiredController {
  @override
  Future<void> loadHired({bool refresh = true, bool showLoading = true}) async {
    setEmpty();
  }
}

void main() {
  testWidgets(
    'My Jobs search remains usable with a landscape keyboard and large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(640, 360);
      tester.view.padding = const FakeViewPadding(top: 24, left: 24, right: 12);
      tester.view.viewPadding = const FakeViewPadding(
        top: 24,
        left: 24,
        right: 12,
        bottom: 24,
      );
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      Get.put<JobsController>(_Jobs());
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => GetMaterialApp(
            theme: AppThemes.lightTheme,
            locale: const Locale('hi', 'IN'),
            translationsKeys: const {'hi_IN': hiIN},
            home: const JobsListScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final search = find.byType(TextField);
      await tester.tap(search);
      tester.view.viewInsets = const FakeViewPadding(bottom: 205);
      await tester.pumpAndSettle();
      expect(search.hitTestable(), findsOneWidget);
      final bounds = tester.getRect(search);
      expect(bounds.left, greaterThanOrEqualTo(24));
      expect(bounds.bottom, lessThanOrEqualTo(155));
      await tester.enterText(search, 'Job');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller!.text, 'Job');
      final list = find.byKey(
        const PageStorageKey<String>('employer_jobs_0_0'),
      );
      final results = find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first;
      final job = find.text('Job 0');
      await tester.scrollUntilVisible(job, 70, scrollable: results);
      await Scrollable.ensureVisible(tester.element(job), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(job.hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'long Hindi job cards keep duplicate and status actions reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 580);
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      final job = JobModel.fromJson({
        'id': '42',
        'title': 'कार्यालय संचालन और ग्राहक सेवा के लिए वरिष्ठ समन्वयक',
        'company_name': 'भोपाल कार्यालय और ग्राहक सेवा समूह',
        'location_display': 'महाराणा प्रताप नगर, भोपाल, मध्य प्रदेश',
        'category_tag': 'ग्राहक सेवा और कार्यालय प्रशासन',
        'status': 'active',
        'is_active': true,
      });
      final jobs = _Jobs(items: [job]);
      Get.put<JobsController>(jobs);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => GetMaterialApp(
            theme: AppThemes.lightTheme,
            locale: const Locale('hi', 'IN'),
            translationsKeys: const {'hi_IN': hiIN},
            home: const JobsListScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byType(Switch);
      await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(toggle.hitTestable(), findsOneWidget);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(jobs.toggled, ('42', false));

      final duplicate = find.byTooltip(hiIN[TKeys.duplicateJob]!);
      await Scrollable.ensureVisible(tester.element(duplicate), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(duplicate);
      await tester.pumpAndSettle();
      final confirm = find.text(hiIN[TKeys.yesDuplicate]!);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(jobs.duplicated, '42');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dashboard jumps show the matching header on all jobs tabs', (
    tester,
  ) async {
    addTearDown(Get.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final jobs = Get.put<JobsController>(_Jobs());
    Get.put<JobRequestsController>(_Requests());
    Get.put<HiredController>(_Hired());

    // The dashboard can request a destination before the jobs page is built.
    jobs.openJobsSubTab(2);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => GetMaterialApp(
          theme: AppThemes.buildLightTheme(
            const Color(0xFF2555A0),
            Colors.white,
          ),
          locale: const Locale('en', 'US'),
          translationsKeys: const {'en_US': enUS},
          home: JobsListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder title(String label) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(label));
    expect(title('Available Candidates'), findsOneWidget);

    const destinations = [
      'Active Jobs',
      'Inactive Jobs',
      'Available Candidates',
      'Hired Staff',
      'Drafts',
    ];
    for (var tab = 0; tab < destinations.length; tab++) {
      jobs.openJobsSubTab(tab);
      await tester.pumpAndSettle();
      final heading = title(destinations[tab]);
      expect(heading, findsOneWidget);
      final titleColor = Theme.of(
        tester.element(heading),
      ).colorScheme.onSurface;
      expect(tester.widget<Text>(heading).style?.color, titleColor);
      const offWhite = Color(0xFFFAF9F6);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        offWhite,
      );
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        offWhite,
      );
      expect(Theme.of(tester.element(heading)).cardColor, Colors.white);

      if (tab == 0) {
        final list = find.byWidgetPredicate(
          (widget) =>
              widget is ListView && widget.scrollDirection == Axis.vertical,
        );
        await tester.drag(list, const Offset(0, -300));
        await tester.pumpAndSettle();
        final scrollable = find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first;
        expect(
          tester.state<ScrollableState>(scrollable).position.pixels,
          greaterThan(0),
        );
        final bar = tester.widget<AppBar>(find.byType(AppBar));
        expect(bar.scrolledUnderElevation, 0);
        expect(bar.surfaceTintColor, Colors.transparent);
        expect(tester.widget<Text>(heading).style?.color, titleColor);
      }
    }
    expect(tester.takeException(), isNull);
  });
}
