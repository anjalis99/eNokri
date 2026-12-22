import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ohoenokri/app/controllers/category_jobs_controller.dart';
import 'package:ohoenokri/app/controllers/home_controller.dart';
import 'package:ohoenokri/app/controllers/job_request_form_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/job_request_repository.dart';
import 'package:ohoenokri/app/data/user_storage.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/views/job_request/job_request_form_view.dart';
import 'package:ohoenokri/app/widgets/job_filter_sheet.dart';
import 'package:ohoenokri/core/session/account_type.dart';
import 'package:ohoenokri/core/session/session_manager.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/models/user_requirement_model.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_request_detail_controller.dart';
import 'package:ohoenokri/employer/network/api_exception.dart';
import 'package:ohoenokri/employer/repositories/user_requirement_repository.dart';
import 'package:ohoenokri/employer/routes/app_routes.dart';
import 'package:ohoenokri/employer/routes/auth_middleware.dart';
import 'package:ohoenokri/employer/storage/app_preferences.dart';

class _RecordingJobRequestRepository extends JobRequestRepository {
  _RecordingJobRequestRepository(ApiService api) : super(apiService: api);

  final submissions = <Map<String, String>>[];

  @override
  Future<Map<String, dynamic>> submitRequirement(
    Map<String, String> fields, {
    String? filePath,
    String fileFieldName = 'resume',
  }) async {
    submissions.add(Map.of(fields));
    return {'success': true};
  }
}

class _HireNotFoundRepository extends UserRequirementRepository {
  final requests = <String>[];

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> updateStatus({
    required String requirementId,
    required String action,
    String? reason,
  }) async {
    requests.add('$requirementId:$action');
    throw ApiException.notFound('No query results for model [UserJobRequirement]');
  }
}

void main() {
  late Directory storageDir;
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    storageDir = await Directory.systemTemp.createTemp('enokri_api_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageDir.path,
        );
    await GetStorage('GetStorage', storageDir.path).initStorage;
    await GetStorage(SessionManager.employerBox, storageDir.path).initStorage;
  });

  tearDown(() async {
    UserStorage().clear();
    AppPreferences.clearAll();
    SessionManager.clearActive();
    await GetStorage().save();
    await GetStorage(SessionManager.employerBox).save();
  });

  tearDownAll(() async {
    // GetStorage also writes a backup asynchronously on Windows.
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await storageDir.delete(recursive: true);
        return;
      } on PathAccessException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  for (final status in [400, 401, 403, 404, 422, 429, 500]) {
    test('status requests preserve $status and reject it as a success', () async {
      final client = MockClient((_) async => http.Response(
        '{"message":"Fixture error"}',
        status,
      ));
      addTearDown(client.close);
      final result = await ApiService.withClient(client).getWithAuthStatus('/fixture');
      expect(result.statusCode, status);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Fixture error');
    });
  }

  test('a malformed success response fails and a 204 can be empty', () async {
    final client = MockClient((request) async => request.url.path.endsWith('/bad')
        ? http.Response('Unexpected fixture response', 200)
        : http.Response('', 204));
    addTearDown(client.close);
    final api = ApiService.withClient(client);
    expect((await api.getWithAuthStatus('/bad')).isSuccess, isFalse);
    expect((await api.postWithAuthStatus('/empty')).isSuccess, isTrue);
  });

  test('All Jobs uses the public feed while categories use the seeker session', () async {
    UserStorage().saveUser({
      'token': 'fixture-seeker',
      'user': {'id': 1, 'city_id': 7},
    });
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final page = int.parse(request.url.queryParameters['page']!);
      final city = page == 1 ? 'Indore' : 'Hamirpur';
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': [
              {'id': page, 'title': 'Job $page', 'city': city},
            ],
            'pagination': {'current_page': page, 'last_page': 2},
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final api = ApiService.withClient(client);

    final allJobs = Get.put(
      CategoryJobsController(apiService: api, args: {'isAllJobs': true}),
      tag: 'all-jobs',
    );
    addTearDown(() => Get.delete<CategoryJobsController>(tag: 'all-jobs'));
    await allJobs.ready;
    await allJobs.loadMore();
    expect(allJobs.jobs.map((job) => job.location), ['Indore', 'Hamirpur']);

    await allJobs.fetchJobs(refresh: true);
    expect(
      requests.map((request) => request.url.queryParameters),
      [
        {'page': '1', 'per_page': '20'},
        {'page': '2', 'per_page': '20'},
        {'page': '1', 'per_page': '20'},
      ],
    );
    for (final request in requests) {
      expect(request.url.path, endsWith('/jobs/filters'));
      expect(request.headers['Authorization'], isNull);
    }

    final category = Get.put(
      CategoryJobsController(
        apiService: api,
        defaultCityId: 7,
        args: {'categoryId': 48},
      ),
      tag: 'category-jobs',
    );
    addTearDown(() => Get.delete<CategoryJobsController>(tag: 'category-jobs'));
    await category.ready;
    await category.applyFilters(const JobFilterResult(cityId: 9));
    await category.applyFilters(const JobFilterResult());

    expect(requests, hasLength(6));
    for (final request in requests.skip(3)) {
      expect(request.url.path, endsWith('/job-categories/48/jobs'));
      expect(request.headers['Authorization'], 'Bearer fixture-seeker');
    }
    expect(
      requests.skip(3).map((request) => request.url.queryParameters['city_id']),
      ['7', '9', '7'],
    );
  });

  test('home checks the seeker listings behind each published category count', () async {
    final requestedCities = <String?>[];
    final listingPages = <String>[];
    var requestFails = false;
    var jobsStillOpen = true;
    final client = MockClient((request) async {
      final params = request.url.queryParameters;
      if (request.url.path.endsWith('/job-categories')) {
        expect(params['tree'], '1');
        requestedCities.add(params['city_id']);
        if (requestFails) return http.Response('{"success":false}', 503);
        return http.Response(
          '{"success":true,"data":{"categories":['
          '{"id":97,"name":"IT","published_jobs_count":3},'
          '{"id":100,"name":"Office Administration","published_jobs_count":1},'
          '{"id":102,"name":"Mechanical","published_jobs_count":0}]}}',
          200,
        );
      }

      if (request.url.path.endsWith('/employer/categories')) {
        return http.Response(
          '{"success":true,"data":{"categories":['
          '{"id":103,"name":"New Category","published_jobs_count":0}]}}',
          200,
        );
      }
      expect(params['city_id'], '336');
      final id = params['parent_category_id']!;
      final page = int.parse(params['page']!);
      listingPages.add('$id/$page');
      final auth = request.headers['Authorization'];
      final items = switch ((id, page)) {
        ('97', 1) => [
          {'id': 10, 'title': 'Filled role', 'remaining_openings': 0},
          {'id': 11, 'title': 'Closed role', 'job_state': 'closed'},
        ],
        ('97', 2) when jobsStillOpen => [
          {'id': 12, 'title': 'Open IT role'},
        ],
        ('103', 1) when jobsStillOpen => [
          {'id': 15, 'title': 'New city role', 'city_id': 336},
        ],
        ('100', 1) when auth == null || UserStorage().userType == 'uneducated' => [
          {'id': 13, 'title': 'Public listing for another profile type'},
        ],
        _ => <Map<String, Object>>[],
      };
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': items,
            'recommended_jobs': [
              {'id': 14, 'title': 'Recommendation in another category'},
            ],
            'pagination': {'current_page': page, 'last_page': id == '97' ? 2 : 1},
          },
        }),
        200,
      );
    });
    final home = HomeController(categoriesApi: ApiService.withClient(client));
    addTearDown(client.close);
    addTearDown(home.onClose);

    await home.fetchCategories();
    expect(requestedCities, isEmpty);
    expect(home.allCategories, isEmpty);

    UserStorage().saveUser({
      'token': 'fixture-seeker',
      'user': {'id': 1, 'city_id': 336, 'user_type': 'educated'},
    });
    await home.fetchCategories();
    expect(requestedCities, [null]);
    expect(listingPages, unorderedEquals(['97/1', '97/2', '100/1', '102/1', '103/1']));
    expect(home.allCategories.map((category) => category.name), ['IT', 'New Category']);
    expect(home.homeCategoryPreview(14).map((c) => c.name), ['IT', 'New Category']);

    requestFails = true;
    await home.fetchCategories(forceRefresh: true);
    expect(home.hasCategoriesError.value, isTrue);
    expect(home.allCategories.map((c) => c.name), ['IT', 'New Category']);

    requestFails = false;
    jobsStillOpen = false;
    await home.fetchCategories(forceRefresh: true);
    expect(home.hasCategoriesError.value, isFalse);
    expect(home.allCategories, isEmpty);
    expect(home.homeCategoryPreview(14), isEmpty);

    UserStorage().updateUserType('uneducated');
    home.refreshFromStorage();
    await home.fetchCategories();
    expect(home.allCategories.single.name, 'Office Administration');
  });

  test('changing city ignores an older categories response', () async {
    final lateBhopal = Completer<http.Response>();
    final requestedCities = <String?>[];
    var firstTreeRequest = true;
    final client = MockClient((request) async {
      final city = request.url.queryParameters['city_id'];
      if (request.url.path.endsWith('/employer/categories')) {
        return http.Response('{"success":true,"data":{"categories":[]}}', 200);
      }
      if (request.url.path.endsWith('/jobs/filters')) {
        return http.Response(
          '{"success":true,"data":{"items":[{"id":32,"title":"Open role"}]}}',
          200,
        );
      }
      requestedCities.add(city);
      if (firstTreeRequest) {
        firstTreeRequest = false;
        return lateBhopal.future;
      }
      return http.Response(
        '{"success":true,"data":{"categories":[{"id":2,"name":"Mechanical",'
        '"published_jobs_count":1}]}}',
        200,
      );
    });
    final home = HomeController(categoriesApi: ApiService.withClient(client));
    addTearDown(client.close);
    addTearDown(home.onClose);

    UserStorage().setLocation(cityId: 336, cityName: 'Bhopal');
    final oldRequest = home.fetchCategories();

    UserStorage().setLocation(cityId: 349, cityName: 'Indore');
    home.refreshFromStorage();
    await home.fetchCategories();
    expect(home.allCategories.single.name, 'Mechanical');

    lateBhopal.complete(http.Response(
      '{"success":true,"data":{"categories":[{"id":1,"name":"IT",'
      '"published_jobs_count":2}]}}',
      200,
    ));
    await oldRequest;
    expect(requestedCities, [null, null]);
    expect(home.homeCategoryPreview(14).single.name, 'Mechanical');
  });

  test('a stale seeker 401 cannot clear the replacement session', () async {
    UserStorage().saveUser({'token': 'fixture-first', 'user': {'id': 1}});
    SessionManager.setActive(AccountType.user);

    final sent = Completer<http.Request>();
    final response = Completer<http.Response>();
    final client = MockClient((request) {
      sent.complete(request);
      return response.future;
    });
    addTearDown(client.close);

    final request = ApiService.withClient(client).getWithAuthStatus('/fixture');
    expect((await sent.future).headers['Authorization'], 'Bearer fixture-first');
    UserStorage().saveUser({'token': 'fixture-second', 'user': {'id': 2}});
    response.complete(http.Response('{"message":"Expired"}', 401));

    expect((await request).statusCode, 401);
    expect(UserStorage().token, 'fixture-second');
    expect(SessionManager.activeType, AccountType.user);
  });

  test('a public auth failure leaves the active seeker session intact', () async {
    UserStorage().saveUser({'token': 'fixture-active', 'user': {'id': 1}});
    SessionManager.setActive(AccountType.user);
    final client = MockClient((_) async => http.Response('{"success":false}', 401));
    addTearDown(client.close);
    final result = await ApiService.withClient(client).post('/fixture');
    expect(result['success'], isFalse);
    expect(UserStorage().token, 'fixture-active');
  });

  testWidgets('hire 404 keeps the original status and does not retry with a different ID', (tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        builder: (_, _) => const GetMaterialApp(home: Scaffold()),
      ),
    );
    final repo = _HireNotFoundRepository();
    final controller = EmployerJobRequestDetailController(repository: repo)
      ..requirementId = 'requirement-42'
      ..requirement.value = UserRequirementModel.fromJson({
        'id': 'model-7',
        'status': 'shortlisted',
      });
    expect(controller.canHire, isTrue);

    final request = controller.hire();
    await tester.pumpAndSettle();
    await tester.tap(find.text(TKeys.hire));
    await tester.pumpAndSettle();
    await request;
    expect(repo.requests, ['requirement-42:hire']);
    expect(controller.statusTab, 'shortlisted');
    expect(AppPreferences.getHiredStaffIds(), isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Need Work loads the full tree and submits the selected IDs', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      UserStorage().saveUser({
        'token': 'fixture-seeker',
        'user': {
          'id': 1,
          'full_name': 'Fixture Seeker',
          'mobile': '9990000000',
          'dob': '1995-01-01',
          'user_type': 'uneducated',
          'city_id': 4,
          'locality_id': 5,
          'locality_type': 'tehsil',
        },
      });
      await GetStorage().save();
    });
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/profile')) {
        return http.Response('{"success":false}', 200);
      }
      expect(request.url.path, endsWith('/employer/categories'));
      expect(request.url.queryParameters['tree'], '1');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'categories': [
              for (var id = 1; id <= 25; id++)
                {'id': id, 'name': 'Category $id'},
              {
                'id': 84,
                'name': 'Teaching / Education',
                'subcategories': [
                  {'id': 481, 'name': 'School Teacher', 'job_category_id': 84},
                ],
              },
            ],
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final api = ApiService.withClient(client);
    final repository = _RecordingJobRequestRepository(api);
    final controller = JobRequestFormController(
      apiService: api,
      repository: repository,
    );
    Get.put<AppSettingsService>(AppSettingsService());
    await tester.runAsync(() async {
      expect(await repository.fetchCategories(), hasLength(26));
      Get.put<JobRequestFormController>(controller, permanent: true);
      if (controller.isInitializing.value) {
        await controller.isInitializing.stream.firstWhere((loading) => !loading);
      }
    });
    addTearDown(() => Get.delete<JobRequestFormController>(force: true));
    await tester.pumpWidget(
      GetMaterialApp(
        getPages: [
          GetPage(
            name: '/need-work-test',
            page: () => const JobRequestFormView(),
          ),
        ],
        home: Scaffold(
          body: TextButton(
            onPressed: () => Get.toNamed<void>('/need-work-test'),
            child: const Text('Open Need Work'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Need Work'));
    await tester.pumpAndSettle();
    expect(controller.parentCategories, hasLength(26));

    final category = find.descendant(
      of: find.byKey(controller.categoryFieldKey),
      matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
    );
    final subcategory = find.descendant(
      of: find.byKey(controller.subcategoryFieldKey),
      matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
    );
    final submit = find.text('submit_job_request');

    await tester.tap(category);
    await tester.pumpAndSettle();
    final search = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(search, 'Teaching');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teaching / Education'));
    await tester.pumpAndSettle();
    expect(subcategory, findsOneWidget);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('please_select_subcategory'), findsOneWidget);
    expect(repository.submissions, isEmpty);

    await tester.ensureVisible(subcategory);
    await tester.tap(subcategory);
    await tester.pumpAndSettle();
    await tester.tap(find.text('School Teacher'));
    await tester.pumpAndSettle();

    controller.onParentCategorySelected(controller.parentCategories.first);
    await tester.pumpAndSettle();
    expect(subcategory, findsNothing);
    expect(controller.selectedSubcategoryId, isNull);
    controller.onParentCategorySelected(controller.parentCategories.last);
    controller.onSubcategorySelected(controller.subcategories.single);
    await tester.pumpAndSettle();

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(repository.submissions.single, containsPair('job_category_id', '84'));
    expect(repository.submissions.single, containsPair('subcategory_id', '481'));
    expect(repository.submissions.single, containsPair('full_name', 'Fixture Seeker'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  test('inbox route guards require an authenticated and active role', () {
    final seekerGuard = AppPages.pages
        .firstWhere((page) => page.name == Routes.notifications)
        .middlewares!
        .single;
    final employerGuard = AuthMiddleware();
    expect(seekerGuard.redirect(Routes.notifications)?.name, Routes.login);
    expect(employerGuard.redirect(AppRoutes.notifications)?.name, AppRoutes.login);

    UserStorage().saveUser({'token': 'fixture-seeker', 'user': {'id': 1}});
    AppPreferences.saveToken('fixture-employer');
    AppPreferences.setLoggedIn(true);
    SessionManager.setActive(AccountType.user);
    expect(seekerGuard.redirect(Routes.notifications), isNull);
    expect(SessionManager.notificationOwnerId(AccountType.user), 'user:1');
    expect(SessionManager.notificationOwnerId(AccountType.employer), isNull);
    expect(employerGuard.redirect(AppRoutes.notifications)?.name, AppRoutes.login);

    SessionManager.setActive(AccountType.employer);
    expect(seekerGuard.redirect(Routes.notifications)?.name, Routes.login);
    expect(employerGuard.redirect(AppRoutes.notifications), isNull);
  });
}
