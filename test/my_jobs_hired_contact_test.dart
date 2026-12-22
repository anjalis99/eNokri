import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/controllers/my_job_requests_controller.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/data/application_model.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/user_storage.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/views/my_jobs/my_jobs_tab.dart';

class _Jobs extends MyJobsController {
  final details = Completer<HiredJobDetails?>();
  final lookedUp = <int>[];
  int refreshes = 0;

  @override
  void onInit() {}

  @override
  Future<void> fetchApplications({
    bool silent = false,
    bool afterCurrent = false,
  }) async {
    refreshes++;
  }

  @override
  Future<HiredJobDetails?> loadHiredJobDetails(ApplicationModel app) {
    lookedUp.add(app.id);
    return details.future;
  }
}

class _Seeker implements UserStorage {
  @override
  bool get isLoggedIn => true;

  @override
  String get userId => 'seeker-fixture';

  @override
  String get token => 'fixture-token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ApplicationsApi implements ApiService {
  final requests = <String>[];

  @override
  Future<dynamic> getWithAuth(String endpoint) async {
    requests.add(endpoint);
    return {
      'success': true,
      'data': {
        'items': [
          {
            'id': 42,
            'status': 'hired',
            'job_title': 'Manager',
            'mobile': '9000000000',
            'hired_by': {'mobile': '+91 98765 43210', 'hr_mobile': '8888888888'},
            'job': {'id': 123, 'location_display': 'Indore'},
          },
          {
            'id': 43,
            'status': 'shortlisted',
            'job_title': 'Assistant',
            'hired_by': {'mobile': '9999999999'},
          },
        ],
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ApiJobs extends MyJobsController {
  _ApiJobs(_ApplicationsApi api) : super(apiService: api, storage: _Seeker());

  @override
  void onInit() {}
}

class _Requests extends MyJobRequestsController {
  int refreshes = 0;

  @override
  Future<void> fetchRequests({bool silent = false}) async {
    refreshes++;
  }
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Poppins');
    font.addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    font.addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('My Jobs header and Need Work stay fixed at 320px and ${scale}x text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      final jobs = Get.put<MyJobsController>(_Jobs()) as _Jobs;
      jobs.applications.assignAll(List.generate(12, (index) => ApplicationModel.fromJson({
        'id': index + 1,
        'job_title': 'Application ${index + 1}',
        'status': 'applied',
      })));
      final requests = Get.put<MyJobRequestsController>(_Requests()) as _Requests;
      Get.put(AppSettingsService());
      final items = List.generate(12, (index) => JobRequestModel.fromJson({
        'id': index + 1,
        'category_name': 'Request ${index + 1}',
        'status': 'active',
      }));
      requests.requests.assignAll(items);

      const nav = Key('bottom-nav');
      await tester.pumpWidget(GetMaterialApp(
        locale: const Locale('en'),
        translationsKeys: const {
          'en': {
            'nav_my_jobs': 'My Jobs',
            'my_jobs_intro': 'Track your applications and job requests',
            'my_jobs_tab_nearby': 'My Applications',
            'my_jobs_tab_job_requests': 'Job Requests',
            'create_job_request': 'Need Work',
          },
        },
        theme: ThemeData(fontFamily: 'Poppins'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(
          extendBody: true,
          body: MyJobsTab(),
          bottomNavigationBar: SizedBox(key: nav, height: 80),
        ),
      ));
      await tester.pumpAndSettle();

      final header = [
        find.text('My Jobs'),
        find.text('Track your applications and job requests'),
        find.byType(TabBar),
      ];
      final headerRects = header.map(tester.getRect).toList();
      final headerPanel = find.byKey(const ValueKey('my_jobs_header'));
      final panelRect = tester.getRect(headerPanel);
      expect(panelRect.left, 0);
      expect(panelRect.width, 320);
      expect(panelRect.top, 24);
      for (final rect in headerRects) {
        expect(rect.left, greaterThan(panelRect.left));
        expect(rect.right, lessThan(panelRect.right));
        expect(rect.top, greaterThan(panelRect.top));
        expect(rect.bottom, lessThan(panelRect.bottom));
      }
      final tabBar = header.last;
      final applicationList = find.byKey(const PageStorageKey('my_jobs_nearby_list'));
      final requestList = find.byKey(const PageStorageKey('my_jobs_requests_list'));
      final button = find.byType(FloatingActionButton);
      Finder scrollable(Finder list) => find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      ScrollPosition position(Finder list) =>
          tester.state<ScrollableState>(scrollable(list)).position;
      void expectFixedHeader() {
        expect(tester.getRect(headerPanel), panelRect);
        expect(header.map(tester.getRect), headerRects);
      }

      expect(button, findsNothing);
      expect(tester.getRect(applicationList).top, panelRect.bottom);
      final firstApplication = find.text('Application 1');
      final applicationStyle = tester.widget<Text>(firstApplication).style;
      final applicationLeft = tester.getTopLeft(firstApplication).dx;
      await tester.drag(applicationList, const Offset(0, 230));
      await tester.pumpAndSettle();
      expect(jobs.refreshes, 1);
      position(applicationList).jumpTo(150);
      await tester.pumpAndSettle();
      expectFixedHeader();
      expect(tester.widget<TabBar>(tabBar).controller?.index, 0);

      await tester.tap(find.text('Job Requests'));
      await tester.pumpAndSettle();
      final firstRequest = find.text('Request 1');
      expect(tester.widget<Text>(firstRequest).style, applicationStyle);
      expect(tester.getTopLeft(firstRequest).dx, applicationLeft);
      expect(tester.getRect(requestList).top, panelRect.bottom);
      final buttonBounds = tester.getRect(button);
      expect(buttonBounds.height, closeTo(52, 0.01));
      expect(buttonBounds.right, closeTo(304, 0.01));
      expect(buttonBounds.bottom, closeTo(tester.getRect(find.byKey(nav)).top - 16, 0.01));
      expect(tester.widget<ListView>(requestList).padding!.resolve(TextDirection.ltr).bottom,
          greaterThanOrEqualTo(52 + 32 + 80));

      final refreshes = requests.refreshes;
      await tester.drag(requestList, const Offset(0, 230));
      await tester.pumpAndSettle();
      expect(requests.refreshes, refreshes + 1);
      expectFixedHeader();

      await tester.scrollUntilVisible(
        find.text('Request 12'),
        200,
        scrollable: scrollable(requestList),
      );
      position(requestList).jumpTo(position(requestList).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Request 12')).bottom, lessThan(buttonBounds.top));
      expect(tester.getRect(button), buttonBounds);
      expectFixedHeader();
      expect(tester.widget<TabBar>(tabBar).controller?.index, 1);
      final requestOffset = position(requestList).pixels;

      await tester.tap(find.text('My Applications'));
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(position(applicationList).pixels, 150);
      await tester.tap(find.text('Job Requests'));
      await tester.pumpAndSettle();
      expect(position(requestList).pixels, requestOffset);

      requests.requests.assignAll(items.take(1));
      await tester.pumpAndSettle();
      expect(tester.getRect(button), buttonBounds);
      requests.requests.clear();
      requests.isLoading.value = true;
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expectFixedHeader();
      expect(tester.getRect(button), buttonBounds);
      requests.isLoading.value = false;
      await tester.pumpAndSettle();
      expect(find.text('no_job_requests_yet'), findsOneWidget);
      expect(tester.getRect(button), buttonBounds);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('seeker API hiring contact renders directly on My Applications', (
    tester,
  ) async {
    addTearDown(Get.reset);
    final api = _ApplicationsApi();
    final jobs = Get.put<MyJobsController>(_ApiJobs(api));
    Get.put(AppSettingsService());
    await jobs.fetchApplications();

    await tester.pumpWidget(const GetMaterialApp(
      home: Scaffold(body: MyJobsTab()),
    ));
    await tester.pumpAndSettle();

    expect(api.requests, ['/my-applications?page=1&per_page=20']);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('9000000000'), findsNothing);
    expect(find.text('8888888888'), findsNothing);
    expect(find.text('9999999999'), findsNothing);
  });

  testWidgets('My Applications shows fetched contact on the hired card', (
    tester,
  ) async {
    addTearDown(Get.reset);
    final jobs = Get.put<MyJobsController>(_Jobs()) as _Jobs;
    Get.put(AppSettingsService());
    jobs.applications.assignAll([
      ApplicationModel.fromJson({
        'id': 1,
        'job_id': 11,
        'job_title': 'Manager',
        'status': 'hired',
      }),
      ApplicationModel.fromJson({
        'id': 2,
        'job_id': 12,
        'job_title': 'Assistant',
        'status': 'shortlisted',
        'employer_mobile': '9999999999',
      }),
    ]);
    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('en', 'US'),
      translationsKeys: const {
        'en_US': {'employer_mobile_number': 'Employer mobile number'},
      },
      home: const Scaffold(body: MyJobsTab()),
    ));
    expect(jobs.lookedUp, [1]);
    expect(find.byIcon(Icons.phone_outlined), findsOneWidget);
    expect(find.byIcon(Icons.location_on_outlined), findsNothing);

    jobs.details.complete((mobile: '+91 98765 43210', location: 'Indore'));
    await tester.pumpAndSettle();

    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('Indore'), findsOneWidget);
    expect(find.textContaining('9999999999'), findsNothing);
  });
}
