import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ohoenokri/app/widgets/browse_job_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:ohoenokri/app/controllers/job_detail_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/job_model.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/app/views/job_detail/job_detail_view.dart';
import 'package:ohoenokri/shared/app_screen_background.dart';

const _catalog = {'id': 42, 'status': 'active', 'total_openings': 1};

void main() {
  tearDown(() {
    Get.reset();
    Get.clearTranslations();
  });

  testWidgets('detail uses the latest employer name and full category label', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 750);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final api = _JobApi();
    await _openJob(tester, api);
    api.details.single.complete({
      'success': true,
      'data': {
        'job': {
          'id': 42,
          'status': 'active',
          'employer': {'name': 'Updated Name', 'display_name': 'Old (Employer)'},
          'category_tag': 'Electri...',
          'subcategory': {'name': 'Industrial Electrical Maintenance'},
        },
      },
    });
    await tester.pumpAndSettle();
    expect(find.text('Updated Name'), findsOneWidget);
    expect(find.text('Old (Employer)'), findsNothing);
    final label = tester.renderObject<RenderParagraph>(
      find.text('INDUSTRIAL ELECTRICAL MAINTENANCE'),
    );
    expect(label.didExceedMaxLines, isFalse);
  });

  testWidgets('list category wraps without truncating the full label', (tester) async {
    final job = JobModel.fromJson({
      ..._catalog,
      'title': 'Electrician',
      'category_tag': 'Electri...',
      'subcategory_name': 'Industrial Electrical Maintenance',
      'employer': {'name': 'Updated Name'},
      'posted_at': {'date': '17/12/2026'},
    });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 300, child: BrowseJobCard(job: job)),
      ),
    ));
    final label = tester.renderObject<RenderParagraph>(
      find.text('INDUSTRIAL ELECTRICAL MAINTENANCE'),
    );
    expect(label.didExceedMaxLines, isFalse);
    expect(find.text('Updated Name'), findsOneWidget);
  });

  testWidgets('applications from other seekers do not disable Apply Now', (
    tester,
  ) async {
    final api = _JobApi();
    await _openJob(tester, api);
    expect(_button(tester, 'job_checking_availability').onPressed, isNull);
    expect(find.byWidgetPredicate((widget) =>
        widget is Material && widget.color == appScreenBackground), findsWidgets);

    api.details.single.complete(_detail(applications: 1));
    await tester.pumpAndSettle();

    expect(_button(tester, 'apply_now').onPressed, isNotNull);
    expect(api.submits, 0);
  });

  testWidgets('the same applicant sees Applied and cannot apply again', (
    tester,
  ) async {
    final api = _JobApi();
    await _openJob(tester, api);
    api.details.single.complete(_detail(applications: 0, alreadyApplied: true));
    await tester.pumpAndSettle();

    expect(_button(tester, 'status_applied').onPressed, isNull);
    expect(api.submits, 0);
  });

  testWidgets('submit rechecks capacity before sending the application', (
    tester,
  ) async {
    final api = _JobApi();
    final controller = await _openJob(tester, api);
    api.details.single.complete(_detail(applications: 0));
    await tester.pumpAndSettle();
    expect(_button(tester, 'apply_now').onPressed, isNotNull);

    final submitting = controller.applyForJob(
      fullName: 'Test applicant',
      mobile: '',
      dob: '2000-01-01',
      description: '',
      resumePath: 'fixture.pdf',
    );
    expect(api.details, hasLength(2));
    api.details.last.complete(_detail(applications: 1, hired: 1));
    await submitting;
    await tester.pumpAndSettle();

    expect(_button(tester, 'job_applications_unavailable').onPressed, isNull);
    expect(api.submits, 0);
  });
}

Future<JobDetailController> _openJob(WidgetTester tester, _JobApi api) async {
  Get.put(AppSettingsService());
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppThemes.buildLightTheme(const Color(0xFF2555A0), Colors.white),
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const SizedBox.shrink()),
        GetPage(
          name: '/capacity-test-job',
          page: () => const JobDetailView(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => JobDetailController(apiService: api));
          }),
        ),
      ],
    ),
  );
  unawaited(
    Get.toNamed<void>('/capacity-test-job', arguments: JobModel.fromJson(_catalog)),
  );
  await tester.pumpAndSettle();
  return Get.find<JobDetailController>();
}

ElevatedButton _button(WidgetTester tester, String label) =>
    tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, label),
    );

Map<String, Object> _detail({
  required int applications,
  int hired = 0,
  bool alreadyApplied = false,
}) => {
  'success': true,
  'data': {
    'job': {'id': 42, 'status': 'active'},
    'applications_count': applications,
    'hired_count': hired,
    'has_applied': alreadyApplied,
  },
};

class _JobApi implements ApiService {
  final details = <Completer<dynamic>>[];
  int submits = 0;

  @override
  Future<dynamic> getWithAuth(String endpoint) {
    if (endpoint != '/jobs/42') return Future.value({'success': false});
    final result = Completer<dynamic>();
    details.add(result);
    return result.future;
  }

  @override
  Future<dynamic> postMultipartWithFileAndAuth(
    String endpoint, {
    Map<String, String>? fields,
    String? filePath,
    String fileFieldName = 'file',
    http.MultipartFile? attachment,
  }) async {
    submits++;
    return {'success': false};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
