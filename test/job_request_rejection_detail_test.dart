import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/job_request_detail_controller.dart';
import 'package:ohoenokri/app/controllers/localization_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/data/job_request_repository.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/app/views/account/job_request_detail_view.dart';
import 'package:ohoenokri/app/widgets/application_rejection_reason.dart';
import 'package:ohoenokri/app/widgets/job_request_status_chip.dart';

void main() {
  const firstReason =
      'The role requires weekend availability.\n'
      'The team could not offer a weekday-only shift at this location.';
  const secondReason = 'The position requires a commercial driving licence.';
  const fallback = 'No rejection reason provided by the employer.';

  setUpAll(() async {
    final font = FontLoader('Poppins');
    font.addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    font.addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  testWidgets('request details show only the selected rejected request reason', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);
    Get.put<LocalizationController>(_TestLocalization());

    final api = _RequestApi({
      11: {
        'requirement': {'id': 11, 'status': 'rejected', 'rejection_reason': null},
        'rejection_reason': '  $firstReason  ',
      },
      12: {
        'id': '12',
        'status': 'active',
        'employer_action': {'action': 'reject', 'reason': secondReason},
      },
      13: {'id': 13, 'status': 'rejected', 'rejection_reason': '  '},
      for (final entry in {14: 'pending', 15: 'shortlisted', 16: 'hired'}.entries)
        entry.key: {
          'id': entry.key,
          'status': entry.value,
          'rejection_reason': firstReason,
        },
    });
    final repository = JobRequestRepository(apiService: api);
    await tester.pumpWidget(
      GetMaterialApp(
        locale: const Locale('en'),
        translationsKeys: const {
          'en': {
            'rejection_reason': 'Rejection reason',
            'job_request_rejection_reason_unavailable': fallback,
            'status_rejected': 'Rejected',
            'status_active': 'Active',
            'status_shortlisted': 'Shortlisted',
            'status_hired': 'Hired',
            'job_request': 'Job request',
            'job_request_detail_title': 'Job Request Details',
            'request_details': 'Request details',
            'applicant_info': 'Applicant info',
            'shortlisted_employer_details': 'Employer details',
          },
        },
        theme: ThemeData(fontFamily: 'Poppins'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
        getPages: [
          GetPage(
            name: Routes.jobRequestDetail,
            page: () => const JobRequestDetailView(),
            binding: BindingsBuilder(() {
              Get.lazyPut(
                () => JobRequestDetailController(repository: repository),
              );
            }),
          ),
        ],
        home: Scaffold(
          body: ListView(
            children: [
              for (final id in api.responses.keys)
                ListTile(
                  title: Text('Request $id'),
                  onTap: () => Get.toNamed(
                    Routes.jobRequestDetail,
                    arguments: JobRequestModel.fromJson({
                      'id': id,
                      'status': 'pending',
                    }),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final entry in {
      11: firstReason,
      12: secondReason,
      13: fallback,
      14: null,
      15: null,
      16: null,
    }.entries) {
      await tester.tap(find.text('Request ${entry.key}'));
      await tester.pumpAndSettle();
      expect(api.paths.last, '/user-job-requirements/${entry.key}');

      final reason = entry.value;
      if (reason == null) {
        expect(find.byType(ApplicationRejectionReason), findsNothing);
      } else {
        final badge = tester.widget<JobRequestStatusChip>(
          find.byType(JobRequestStatusChip),
        );
        expect(badge.label, 'Rejected');
        expect(find.text('Rejection reason'), findsOneWidget);
        final reasonText = find.text(reason);
        expect(reasonText, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(reasonText);
        expect(paragraph.didExceedMaxLines, isFalse);
      }
      for (final otherReason in [firstReason, secondReason, fallback]) {
        if (otherReason != reason) {
          expect(find.text(otherReason), findsNothing);
        }
      }
      expect(tester.takeException(), isNull);
      Get.back<void>();
      await tester.pumpAndSettle();
    }
  });

  test('detail rejects a mismatched ID and ignores another wrapper reason', () async {
    final api = _RequestApi({
      11: {'id': 12, 'status': 'rejected', 'rejection_reason': secondReason},
      12: {
        'id': 11,
        'rejection_reason': firstReason,
        'requirement': {'id': 12, 'status': 'rejected'},
      },
    });
    final repository = JobRequestRepository(apiService: api);

    expect(await repository.fetchDetail(11), isNull);
    final request = await repository.fetchDetail(12);
    expect(request?.id, 12);
    expect(request?.isRejected, isTrue);
    expect(request?.rejectionReason, isNull);
  });
}

class _TestLocalization extends LocalizationController {
  @override
  // This fixture uses GetMaterialApp translations instead of persisted settings.
  // ignore: must_call_super
  void onInit() {}

  @override
  String translate(String key) => key.tr;
}

class _RequestApi implements ApiService {
  _RequestApi(this.responses);

  final Map<int, Map<String, dynamic>> responses;
  final paths = <String>[];

  @override
  Future<dynamic> getWithAuth(String endpoint) async {
    paths.add(endpoint);
    final id = int.parse(endpoint.split('/').last);
    return {'success': true, 'data': responses[id]};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
