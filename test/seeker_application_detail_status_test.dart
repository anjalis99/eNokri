import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/data/application_model.dart';
import 'package:ohoenokri/app/data/job_model.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/app/views/my_jobs/MyJobsDetails.dart';

class _MyJobsFixture extends MyJobsController {
  @override
  void onInit() {}

  @override
  Future<void> fetchApplications({
    bool silent = false,
    bool afterCurrent = false,
  }) async {}
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Poppins');
    font.addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    font.addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  test('only a hired application exposes a valid employer number', () {
    const employer = '+91 98765 43210';
    final payload = {
      'mobile': '9000000000',
      'hired_by': {'mobile': employer},
      'employer_summary': {'hr_mobile': '8888888888'},
    };
    for (final status in ['applied', 'shortlisted', 'rejected']) {
      expect(ApplicationModel.fromJson({...payload, 'status': status}).employerMobile, isNull);
    }
    expect(ApplicationModel.fromJson({...payload, 'status': 'hired'}).employerMobile, employer);
    expect(ApplicationModel.fromJson({
      'status': 'hired',
      'mobile': '9000000000',
      'employer_mobile': '******3210',
    }).employerMobile, isNull);
  });
  test('hiring action contact takes precedence over the applicant and company', () {
    final app = ApplicationModel.fromJson({
      'id': '42',
      'status': 'hired',
      'mobile': '9000000000',
      'hired_by': 5,
      'application': {'hired_by': {'phone': '+91 98765 43210'}},
      'employer_summary': {'mobile': '8888888888'},
    });
    expect(app.id, 42);
    expect(app.employerMobile, '+91 98765 43210');

    final details = ApplicationModel.hiredJobDetailsFromResponse({
      'success': true,
      'data': {
        'job': {
          'application': {
            'employer_action': {
              'hired_by': {'mobile': '+91 98765 43210'},
            },
          },
        },
      },
    });
    expect(details?.mobile, '+91 98765 43210');
  });

  test('hired job detail parses nested employer contact and city/locality', () {
    final details = ApplicationModel.hiredJobDetailsFromResponse({
      'success': true,
      'data': {
        'job': {
          'employer': {'hr_mobile_display': '+91 98765 43210'},
          'location_display': '',
          'city': {'name': 'Indore'},
          'locality_name': 'Vijay Nagar',
        },
      },
    });
    expect(details?.mobile, '+91 98765 43210');
    expect(details?.location, 'Vijay Nagar, Indore');

    final app = ApplicationModel.fromJson({
      'status': 'hired',
      'job': {'id': 8, 'city_name': 'Indore'},
    });
    expect(app.jobId, 8);
    expect(app.job.location, 'Indore');
    expect(app.employerMobile, isNull);
  });

  test('rejection reasons are read from the applicant and request payloads', () {
    const reason = 'The role requires a different certification.';
    final application = ApplicationModel.fromJson({
      'id': 42,
      'status': 'rejected',
      'rejection_reason': ' $reason ',
    });
    final job = JobModel.fromJson({
      'id': 8,
      'status': 'active',
      'application': {
        'status': 'rejected',
        'employer_action': {'status': 'rejected', 'reason': reason},
      },
    });
    final request = JobRequestModel.fromJson({
      'id': 10,
      'status': 'rejected',
      'reject_reason': reason,
    });
    final hired = ApplicationModel.fromJson({
      'status': 'hired',
      'rejection_reason': reason,
    });
    final empty = ApplicationModel.fromJson({
      'status': 'rejected',
      'rejection_reason': 'null',
    });

    expect(application.rejectionReason, reason);
    expect(job.applicationRejectionReason, reason);
    expect(request.rejectionReason, reason);
    expect(hired.rejectionReason, isNull);
    expect(empty.rejectionReason, isNull);
  });

  testWidgets('open details use the same live status as My Jobs and Home counts', (
    tester,
  ) async {
    addTearDown(Get.reset);
    final jobs = Get.put<MyJobsController>(_MyJobsFixture());
    final preview = ApplicationModel.fromJson({
      'id': 42,
      'status': 'shortlisted',
      'status_label': 'Old server label',
      'employer_mobile': '9876543210',
      'job': {'title': 'Lab assistant'},
    });

    await tester.pumpWidget(
      GetMaterialApp(
        locale: const Locale('en', 'US'),
        translationsKeys: const {
          'en_US': {
            'status_shortlisted': 'Shortlisted',
            'status_hired': 'Hired',
            'status_rejected': 'Rejected',
            'rejection_reason': 'Rejection reason',
          },
        },
        getPages: [
          GetPage(name: Routes.myJobDetail, page: () => const MyJobDetail()),
        ],
        home: Scaffold(
          body: TextButton(
            onPressed: () => Get.toNamed(Routes.myJobDetail, arguments: preview),
            child: const Text('Open application'),
          ),
        ),
      ),
    );

    jobs.applications.assignAll([preview]);
    await tester.tap(find.text('Open application'));
    await tester.pumpAndSettle();
    expect(find.text('Shortlisted'), findsOneWidget);
    expect(jobs.homeActivityCounts['shortlisted'], 1);
    expect(find.text('9876543210'), findsNothing);

    const reason = 'This opening requires a different certification.';
    jobs.applications.assignAll([
      ApplicationModel.fromJson({
        'id': 42,
        'employer_action': {'status': 'rejected', 'reason': reason},
        'job': {'title': 'Lab assistant'},
      }),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Rejection reason'), findsOneWidget);
    expect(find.text(reason), findsOneWidget);

    jobs.applications.assignAll([
      ApplicationModel.fromJson({
        'id': 42,
        'status': 'hired',
        'status_label': 'Outdated server label',
        'employer_summary': {'hr_mobile': '9876543210'},
        'job': {'title': 'Lab assistant'},
      }),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Hired'), findsOneWidget);
    expect(find.text('9876543210'), findsOneWidget);
    expect(find.text('Shortlisted'), findsNothing);
    expect(find.text(reason), findsNothing);
    expect(jobs.homeActivityCounts['hired'], 1);
    expect(jobs.homeActivityCounts['shortlisted'], 0);
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.0)]) {
    testWidgets('Application details fit at $width and ${scale}x text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 640);
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      const resumeUrl = 'https://example.com/applicant-resume.pdf';
      const appliedAt = '18/12/2026, 10:15 AM';
      final urlCalls = <MethodCall>[];
      const urlChannel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(urlChannel, (call) async {
        urlCalls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(urlChannel, null));
      final application = ApplicationModel.fromJson({
        'id': 12,
        'status': 'shortlisted',
        'full_name': 'Asha Rao',
        'mobile': '+91 98765 43210',
        'date_of_birth_display': '01/03/1996',
        'has_resume': true,
        'resume': resumeUrl,
        'applied_at_display': appliedAt,
        'employer_name': 'Northside Medical Centre',
        'job': {
          'title': 'Emergency Department Coordinator',
          'city_name': 'Indore',
          'salary_display': '₹35,000 – ₹48,000',
          'job_type_label': 'Full time',
          'openings_label': '2 positions',
          'experience_required': '4',
        },
      });

      await tester.pumpWidget(
        GetMaterialApp(
          locale: const Locale('en', 'US'),
          translationsKeys: const {
            'en_US': {
              'application_detail': 'Application detail',
              'application_status': 'Application status',
              'application_detail_applicant_info': 'Applicant info',
              'application_detail_job_description': 'Job description',
              'application_detail_experience': '@years years experience',
              'full_name': 'Full name',
              'mobile_number': 'Mobile number',
              'date_of_birth': 'Date of birth',
              'status_shortlisted': 'Shortlisted',
              'applied_on': 'Applied on',
              'resume': 'Resume',
              'view_resume': 'View resume',
              'no_description_added': 'No description added.',
            },
          },
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          getPages: [
            GetPage(name: Routes.myJobDetail, page: () => const MyJobDetail()),
          ],
          home: Scaffold(
            body: TextButton(
              onPressed: () => Get.toNamed(
                Routes.myJobDetail,
                arguments: application,
              ),
              child: const Text('Open application'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open application'));
      await tester.pumpAndSettle();

      final title = find.text('Application detail');
      expect(tester.getCenter(title).dx, closeTo(width / 2, 0.01));
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('Shortlisted'), findsOneWidget);
      expect(find.text('Emergency Department Coordinator'), findsOneWidget);
      expect(find.text('Northside Medical Centre'), findsOneWidget);
      expect(find.text('Indore'), findsOneWidget);
      expect(find.text('₹35,000 – ₹48,000'), findsOneWidget);
      expect(find.text('2 positions'), findsOneWidget);
      expect(find.text('4 years experience'), findsOneWidget);
      expect(find.text(appliedAt), findsOneWidget);
      expect(find.text('Asha Rao'), findsOneWidget);

      final resume = find.widgetWithText(TextButton, 'View resume');
      await tester.ensureVisible(resume);
      await tester.pumpAndSettle();
      expect(tester.getSize(resume).height, greaterThanOrEqualTo(44));
      if (scale == 1.0) {
        await tester.tap(resume);
        await tester.pumpAndSettle();
        expect(urlCalls.map((call) => call.method), ['canLaunch', 'launch']);
        expect(urlCalls.last.arguments['url'], resumeUrl);
      }

      final emptyDescription = find.text('No description added.');
      await tester.ensureVisible(emptyDescription);
      await tester.pumpAndSettle();
      expect(emptyDescription.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      final back = find.byTooltip('Back');
      expect(tester.getSize(back), const Size.square(44));
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('Open application'), findsOneWidget);
    });
  }
}
