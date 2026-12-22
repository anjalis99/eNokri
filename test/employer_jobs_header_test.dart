import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/modules/hired/hired_controller.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_requests_controller.dart';
import 'package:ohoenokri/employer/modules/jobs/jobs_controller.dart';
import 'package:ohoenokri/employer/modules/jobs/screens/jobs_list_screen.dart';

class _Jobs extends JobsController {
  @override
  final jobs = List.generate(
    8,
    (index) => JobModel(id: '$index', companyId: '1', title: 'Job $index'),
  );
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
  Future<void> loadRequests({bool refresh = true, bool showLoading = true}) async {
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
          theme: AppThemes.buildLightTheme(const Color(0xFF2555A0), Colors.white),
          locale: const Locale('en', 'US'),
          translationsKeys: const {'en_US': enUS},
          home: JobsListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder title(String label) => find.descendant(
      of: find.byType(AppBar),
      matching: find.text(label),
    );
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
      final titleColor = Theme.of(tester.element(heading)).colorScheme.onSurface;
      expect(tester.widget<Text>(heading).style?.color, titleColor);
      const offWhite = Color(0xFFFAF9F6);
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, offWhite);
      expect(tester.widget<AppBar>(find.byType(AppBar)).backgroundColor, offWhite);
      expect(Theme.of(tester.element(heading)).cardColor, Colors.white);

      if (tab == 0) {
        final list = find.byWidgetPredicate((widget) =>
            widget is ListView && widget.scrollDirection == Axis.vertical);
        await tester.drag(list, const Offset(0, -300));
        await tester.pumpAndSettle();
        final scrollable = find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        ).first;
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
