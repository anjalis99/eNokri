import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:ohoenokri/app/controllers/account_controller.dart';
import 'package:ohoenokri/app/controllers/home_controller.dart';
import 'package:ohoenokri/app/controllers/my_job_requests_controller.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/application_model.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/data/user_storage.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/views/account/account_view.dart';
import 'package:ohoenokri/app/views/my_jobs/my_jobs_tab.dart';
import 'package:ohoenokri/app/widgets/bottom_nav_bar.dart';
import 'package:ohoenokri/app/widgets/job_status_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storageDirectory;

  setUpAll(() async {
    storageDirectory = await Directory.systemTemp.createTemp('seeker_ui_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageDirectory.path,
        );
    await GetStorage('GetStorage', storageDirectory.path).initStorage;
    final font = FontLoader('Poppins');
    font.addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    font.addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  tearDown(() async {
    Get.reset();
    UserStorage().clear();
    await GetStorage().save();
  });

  tearDownAll(() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await storageDirectory.delete(recursive: true);
        return;
      } on PathAccessException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(390, 844), 1.0),
    (const Size(430, 932), 2.0),
    (const Size(844, 390), 1.5),
  ]) {
    testWidgets('My Jobs and Account fit $size at ${scale}x text', (tester) async {
      final jobs = _registerJobs();
      await _mount(tester, const MyJobsTab(), 3, size, scale);
      final applications = find.text('no_applications_yet');
      await _show(tester, applications);
      expect(applications, findsOneWidget);

      jobs.isLoading.value = true;
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(applications, findsNothing);
      jobs.isLoading.value = false;
      jobs.hasError.value = true;
      jobs.errorMessage.value = 'Fixture error';
      await tester.pumpAndSettle();
      expect(find.text('Fixture error'), findsOneWidget);
      jobs.hasError.value = false;
      await tester.pumpAndSettle();
      await _show(tester, find.text('empty_find_jobs_cta'));
      await tester.tap(find.text('empty_find_jobs_cta'));
      expect(Get.find<HomeController>().tabIndex.value, 1);

      final tabs = find.byType(TabBar);
      await _show(tester, tabs);
      await tester.tap(find.text('my_jobs_tab_job_requests'));
      await tester.pumpAndSettle();
      final create = find.text('create_job_request');
      expect(create, findsOneWidget);
      final nav = find.byType(CurvedBottomNavBar);
      expect(tester.getBottomLeft(create).dy, lessThan(tester.getTopLeft(nav).dy));
      expect(tester.widget<CurvedBottomNavBar>(nav).currentIndex, 3);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
      await tester.runAsync(() async {
        UserStorage().saveUser({
          'token': 'profile-fixture',
          'user': {'id': 1, 'user_type': 'educated'},
        });
        await GetStorage().save();
      });
      final api = _ProfileApi();
      final account = Get.put<AccountController>(_FixtureAccount(api));
      await _mount(tester, const AccountView(embedded: true), 4, size, scale);
      expect(api.endpoints, ['/profile']);
      expect(account.name.value, 'Anurag Gupta');
      expect(find.text('Anurag Gupta'), findsOneWidget);
      expect(find.text('AG'), findsOneWidget);
      await _show(tester, find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(account.isAvailable.value, isFalse);
      await _show(tester, find.text('job_preferences_menu'));
      expect(tester.widget<CurvedBottomNavBar>(nav).currentIndex, 4);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final (width, scale) in [
    (320.0, 1.0),
    (360.0, 1.0),
    (375.0, 1.3),
    (390.0, 1.0),
    (412.0, 1.0),
    (430.0, 2.0),
  ]) {
    testWidgets('Both My Jobs tabs fit status badges at $width and ${scale}x text', (
      tester,
    ) async {
      const labels = {
        'applied': 'Applied',
        'shortlisted': 'Shortlisted',
        'rejected': 'Rejected',
        'selected': 'Selected',
        'hired': 'Hired',
        'pending': 'Pending',
      };
      const title = 'Customer Service and Operations Coordinator';
      final jobs = _registerJobs();
      final requests = Get.find<MyJobRequestsController>();
      await _mount(
        tester,
        const MyJobsTab(),
        3,
        Size(width, 780),
        scale,
        translations: {for (final label in labels.entries) 'status_${label.key}': label.value},
      );

      for (final status in labels.entries) {
        jobs.applications.assignAll([
          ApplicationModel.fromJson({
            'id': 1,
            'job_title': title,
            'status': status.key,
            'employer_mobile': '9999900000',
            'job': {'location': 'Indore'},
          }),
        ]);
        await tester.pumpAndSettle();
        _expectSingleLineBadge(tester, status.value, title);
      }

      await tester.tap(find.text('my_jobs_tab_job_requests'));
      await tester.pumpAndSettle();
      for (final status in labels.entries) {
        requests.requests.assignAll([
          JobRequestModel.fromJson({
            'id': 1,
            'category_name': title,
            'status': status.key,
          }),
        ]);
        await tester.pumpAndSettle();
        _expectSingleLineBadge(tester, status.value, title);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Request details and Need Work open their existing routes', (tester) async {
    _registerJobs();
    Get.find<MyJobRequestsController>().requests.assignAll([
      JobRequestModel.fromJson({
        'id': 1,
        'status': 'hired',
        'category_name': 'Medical / Hospital',
        'city_name': 'Indore',
        'created_at': '2026-12-10T10:28:00',
      }),
    ]);
    await _mount(tester, const MyJobsTab(), 3, const Size(390, 844), 1.0);
    await tester.tap(find.text('my_jobs_tab_job_requests'));
    await tester.pumpAndSettle();
    expect(find.text('status_hired'), findsOneWidget);
    await tester.tap(find.text('Medical / Hospital'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.jobRequestDetail);
    expect((Get.arguments as JobRequestModel).id, 1);
    Get.back();
    await tester.pumpAndSettle();
    await tester.tap(find.text('create_job_request'));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, Routes.jobRequestForm);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Account menu and premium action keep their routes', (tester) async {
    final account = Get.put<AccountController>(_FixtureAccount(_ProfileApi()));
    account.userType.value = 'educated';
    await _mount(tester, const AccountView(embedded: true), 4, const Size(390, 844), 1.0);
    for (final (key, route) in [
      ('premium_view_plans', Routes.premiumPlans),
      ('personal_information_menu', Routes.personalInfo),
      ('premium_my_plan_menu', Routes.premiumPlans),
      ('my_job_requests_menu', Routes.myJobRequests),
      ('job_preferences_menu', Routes.jobPreferences),
    ]) {
      final tile = find.text(key);
      await _show(tester, tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(Get.currentRoute, route);
      Get.back();
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Application badges show display statuses without changing normalized status', (tester) async {
    for (final (raw, canonical, key) in [
      ('applied', 'applied', 'status_applied'),
      ('pending', 'active', 'status_pending'),
      ('shortlisted', 'shortlisted', 'status_shortlisted'),
      ('rejected', 'rejected', 'status_rejected'),
      ('selected', 'hired', 'status_selected'),
      ('hired', 'hired', 'status_hired'),
    ]) {
      final item = ApplicationModel.fromJson({'id': 1, 'status': raw});
      expect(item.status, canonical);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: JobStatusBadge(status: item.status, label: item.statusLabel))),
      );
      expect(find.text(key), findsOneWidget);
    }
  });
}

void _expectSingleLineBadge(WidgetTester tester, String label, String title) {
  final badge = find.byType(JobStatusBadge);
  final text = find.descendant(of: badge, matching: find.text(label));
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final textBounds = tester.getRect(text);
  final badgeBounds = tester.getRect(badge);
  expect(paragraph.maxLines, 1);
  expect(paragraph.softWrap, isFalse);
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(textBounds.left, greaterThan(badgeBounds.left));
  expect(textBounds.right, lessThan(badgeBounds.right));
  expect(badgeBounds.overlaps(tester.getRect(find.text(title))), isFalse);
  if (label == 'Shortlisted') {
    final icon = find.descendant(
      of: badge,
      matching: find.byIcon(Icons.bookmark_outline_rounded),
    );
    expect(tester.getRect(icon).right, lessThan(textBounds.left));
    expect(tester.getCenter(icon).dy, closeTo(textBounds.center.dy, 0.01));
  }
  expect(tester.takeException(), isNull);
}

Future<void> _show(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isNotEmpty) {
    await tester.ensureVisible(finder);
  } else {
    await tester.scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).last);
  }
  await tester.pumpAndSettle();
}

MyJobsController _registerJobs() {
  Get.put(AppSettingsService());
  Get.put<HomeController>(_FixtureHome());
  Get.put<MyJobRequestsController>(_FixtureJobRequests());
  return Get.put<MyJobsController>(_FixtureJobs());
}

Future<void> _mount(
  WidgetTester tester,
  Widget screen,
  int tab,
  Size size,
  double scale, {
  Map<String, String> translations = const {},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      key: ValueKey(tab),
      locale: translations.isEmpty ? null : const Locale('en', 'US'),
      translationsKeys: {'en_US': translations},
      theme: translations.isEmpty ? null : ThemeData(fontFamily: 'Poppins'),
      getPages: [
        for (final route in [
          Routes.jobRequestDetail, Routes.jobRequestForm, Routes.premiumPlans,
          Routes.myJobRequests, Routes.jobPreferences, Routes.personalInfo,
        ])
          GetPage(name: route, page: () => Scaffold(body: Text(route))),
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        extendBody: true,
        body: screen,
        bottomNavigationBar: CurvedBottomNavBar(currentIndex: tab, onTap: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FixtureHome extends HomeController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _FixtureJobs extends MyJobsController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _FixtureJobRequests extends MyJobRequestsController {
  @override
  Future<void> fetchRequests({bool silent = false}) async {}
}

class _FixtureAccount extends AccountController {
  _FixtureAccount(ApiService api) : super(apiService: api);

  @override
  // ignore: must_call_super
  void onInit() {
    refreshFromStorage();
    refreshProfile();
  }

  @override
  Future<void> toggleAvailability(bool value) async {
    isAvailable.value = value;
  }
}

class _ProfileApi implements ApiService {
  final endpoints = <String>[];

  @override
  Future<dynamic> getWithAuth(String endpoint) async {
    endpoints.add(endpoint);
    return {
      'success': true,
      'data': {
        'user': {
          'id': 1,
          'full_name': 'Anurag Gupta',
          'mobile': '9999900000',
          'user_type': 'educated',
        },
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
