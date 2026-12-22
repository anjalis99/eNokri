import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/core/session/account_type.dart';
import 'package:ohoenokri/employer/models/job_shortlist_state.dart';
import 'package:ohoenokri/employer/widgets/job_pipeline_count_chips.dart';

void main() {
  test('merged app has distinct Job Seeker and Employer account types', () {
    expect(AccountType.user, isNot(AccountType.employer));
    expect(AccountType.values.length, 2);
  });

  testWidgets('Provider Home card updates hired count over a stale job row', (
    tester,
  ) async {
    final hired = 1.obs;
    await tester.pumpWidget(
      ScreenUtilInit(
        builder: (_, child) => GetMaterialApp(
          locale: const Locale('en', 'US'),
          translationsKeys: const {
            'en_US': {
              'applied_count': '@count Applied',
              'hired_count': '@count Hired',
            },
          },
          home: Scaffold(body: child),
        ),
        child: Obx(() => JobPipelineSummary(
          job: const {'id': '7', 'applicants_count': 2, 'hired_count': 1},
          hiredCount: hired.value,
        )),
      ),
    );
    expect(find.text('2 Applied'), findsOneWidget);
    expect(find.text('1 Hired'), findsOneWidget);

    hired.value = 2;
    await tester.pump();
    expect(find.text('2 Applied'), findsOneWidget);
    expect(find.text('2 Hired'), findsOneWidget);
    expect(find.text('1 Hired'), findsNothing);
  });

  testWidgets('job title shows only positive counts beside it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> showCounts({required int shortlisted, required int hired}) {
      return tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => GetMaterialApp(
            locale: const Locale('en', 'US'),
            translationsKeys: const {
              'en_US': {
                'shortlisted_count': '@count Shortlisted',
                'hired_count': '@count Hired',
              },
            },
            home: Scaffold(body: child),
          ),
          child: Center(
            child: SizedBox(
              width: 300,
              child: JobTitleWithPipelineCounts(
                title: const Text('Sales associate'),
                shortlistedCount: shortlisted,
                hiredCount: hired,
              ),
            ),
          ),
        ),
      );
    }

    final title = find.text('Sales associate');
    final shortlisted = find.byIcon(Icons.bookmark_outline_rounded);
    final hired = find.byIcon(Icons.verified_outlined);

    await showCounts(shortlisted: 0, hired: 0);
    expect(shortlisted, findsNothing);
    expect(hired, findsNothing);

    await showCounts(shortlisted: 0, hired: 2);
    expect(shortlisted, findsNothing);
    expect(hired, findsOneWidget);
    expect(find.text('2 Hired'), findsOneWidget);
    expect(tester.getTopLeft(hired).dx, greaterThan(tester.getTopLeft(title).dx));
    expect(tester.getTopLeft(hired).dy, lessThan(tester.getBottomLeft(title).dy));

    await showCounts(shortlisted: 3, hired: 0);
    expect(shortlisted, findsOneWidget);
    expect(find.text('3 Shortlisted'), findsOneWidget);
    expect(hired, findsNothing);
    expect(
      tester.getTopLeft(shortlisted).dx,
      greaterThan(tester.getTopLeft(title).dx),
    );
    expect(
      tester.getTopLeft(shortlisted).dy,
      lessThan(tester.getBottomLeft(title).dy),
    );

    await showCounts(shortlisted: 3, hired: 2);
    expect(shortlisted, findsOneWidget);
    expect(hired, findsOneWidget);
  });

  testWidgets('outside cards look up an existing shortlist on first render', (
    tester,
  ) async {
    final response = Completer<int?>();
    final requests = <String>[];
    final shortlists = JobShortlistState(fetchCardCount: (jobId) {
      requests.add(jobId);
      return response.future;
    });

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, child) => GetMaterialApp(
          locale: const Locale('en', 'US'),
          translationsKeys: const {
            'en_US': {'shortlisted_count': '@count Shortlisted'},
          },
          home: Scaffold(body: child),
        ),
        child: Center(
          child: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                JobPipelineSummary(
                  job: const {'id': 7, 'shortlisted_count': 0},
                  shortlistState: shortlists,
                ),
                JobTitleWithPipelineCounts(
                  title: const Text('Sales associate'),
                  shortlistedCount: 0,
                  hiredCount: 0,
                  shortlistState: shortlists,
                  jobId: '7',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('2 Shortlisted'), findsNothing);
    expect(requests, ['7']);
    response.complete(2);
    await tester.pumpAndSettle();

    expect(find.text('2 Shortlisted'), findsNWidgets(2));
    expect(requests, ['7']);
  });

  testWidgets('Provider Home highlights each positive candidate stage', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> showSummary(Map<String, dynamic> job) {
      return tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => GetMaterialApp(
            locale: const Locale('en', 'US'),
            translationsKeys: const {
              'en_US': {
                'applied_count': '@count Applied',
                'shortlisted_count': '@count Shortlisted',
                'hired_count': '@count Hired',
              },
            },
            home: Scaffold(body: child),
          ),
          child: Center(
            child: SizedBox(width: 250, child: JobPipelineSummary(job: job)),
          ),
        ),
      );
    }

    await showSummary({'applicants_count': 0});
    expect(find.byIcon(Icons.people_outline_rounded), findsNothing);
    expect(find.byIcon(Icons.bookmark_outline_rounded), findsNothing);
    expect(find.byIcon(Icons.verified_outlined), findsNothing);

    await showSummary({'applicants_label': '1 Applied'});
    expect(find.text('1 Applied'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_outline_rounded), findsNothing);
    expect(find.byIcon(Icons.verified_outlined), findsNothing);

    await showSummary({
      'candidate_counts': {'applied': '3', 'shortlisted': 2, 'hired': 1},
    });
    expect(find.text('3 Applied'), findsOneWidget);
    expect(find.text('2 Shortlisted'), findsOneWidget);
    expect(find.text('1 Hired'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
