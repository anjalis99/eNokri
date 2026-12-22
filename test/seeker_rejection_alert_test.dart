import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/data/application_model.dart';
import 'package:ohoenokri/app/views/home/home_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, Map<String, String>> translations;
  setUpAll(() async {
    translations = {};
    for (final language in ['en', 'hi']) {
      final json = jsonDecode(
        await rootBundle.loadString('assets/localization/$language.json'),
      ) as Map<String, dynamic>;
      translations[language] = {
        for (final entry in json.entries)
          if (entry.value is String) entry.key: entry.value as String,
      };
    }
  });

  tearDown(() {
    Get.reset();
    Get.clearTranslations();
  });

  testWidgets('seeker Home renders and dismisses a live rejection in Hindi', (
    tester,
  ) async {
    final jobs = _TestMyJobsController();
    ApplicationModel application(String status) => ApplicationModel.fromJson({
      'id': 42,
      'job_title': 'Sales associate',
      'status': status,
    });

    await tester.pumpWidget(
      GetMaterialApp(
        locale: const Locale('hi'),
        translationsKeys: translations,
        home: Scaffold(body: HomeApplicationActivityBanner(controller: jobs)),
      ),
    );
    final message = find.text('आपका आवेदन अस्वीकार कर दिया गया है।');
    jobs.applications.assignAll([application('shortlisted')]);
    await tester.pump();
    expect(message, findsNothing);

    jobs.applications.assignAll([application('rejected')]);
    await tester.pump();
    expect(message, findsOneWidget);
    expect(find.text('Sales associate'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    jobs.applications.assignAll([application('rejected')]);
    await tester.pump();
    expect(message, findsNothing);
  });
}

class _TestMyJobsController implements MyJobsController {
  final _dismissed = <String, String>{}.obs;

  @override
  final applications = <ApplicationModel>[].obs;

  @override
  Map<String, int> get homeActivityCounts =>
      MyJobsController.countHomeActivities(applications);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  ApplicationModel? get nextHomeActivity =>
      MyJobsController.selectHomeActivity(applications, _dismissed);

  @override
  bool dismissHomeActivity(ApplicationModel app) {
    _dismissed[app.id.toString()] = app.status;
    return true;
  }
}
