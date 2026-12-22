import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/data/job_model.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/widgets/browse_job_card.dart';
import 'package:ohoenokri/app/widgets/job_request_card.dart';
import 'package:ohoenokri/app/widgets/job_status_badge.dart';
import 'package:ohoenokri/employer/models/candidate_model.dart';
import 'package:ohoenokri/employer/models/hired_employer_model.dart';
import 'package:ohoenokri/employer/models/user_requirement_model.dart';
import 'package:ohoenokri/employer/modules/candidates/widgets/candidate_card_widget.dart';
import 'package:ohoenokri/employer/modules/hired/widgets/hired_card_widget.dart';
import 'package:ohoenokri/employer/modules/job_requests/widgets/job_request_card_widget.dart';
import 'package:ohoenokri/employer/widgets/status_chip_widget.dart';

const _longText =
    'International customer service and technical support department '
    'with extended descriptions and several locations across the region';

Widget _harness(Widget card, {required double width}) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (context, child) => GetMaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(width == 280 ? 1.6 : 1.0),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: width, child: card),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

JobModel _job(String text) => JobModel(
  id: 1,
  title: text,
  employer: text,
  location: text,
  jobType: 'Full time',
  experience: text,
  salaryDisplay: text,
  date: text,
  categoryTag: text,
  applicationStatus: 'shortlisted',
);

void main() {
  for (final width in [280.0, 390.0]) {
    testWidgets('seeker badges stay at top right on a ${width.toInt()} dp card', (
      tester,
    ) async {
      final factories = <Widget Function(String)>[
        (text) => BrowseJobCard(job: _job(text)),
        (text) => JobRequestCard(
          request: JobRequestModel.fromJson({
            'id': 1,
            'category_name': text,
            'location_display': text,
            'city_name': text,
            'description': text,
            'status': 'active',
          }),
          statusLabel: 'Active',
        ),
      ];
      for (final create in factories) {
        final badge = find.byType(JobStatusBadge);
        await tester.pumpWidget(_harness(create('Office'), width: width));
        await tester.pumpAndSettle();
        final short = tester.getTopRight(badge).dx;
        final top = tester.getTopRight(badge).dy;

        await tester.pumpWidget(_harness(create(_longText), width: width));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getTopRight(badge).dx, closeTo(short, 0.1));
        expect(tester.getTopRight(badge).dy, closeTo(top, 0.1));
      }
    });

    testWidgets('provider badges stay at top right on a ${width.toInt()} dp card', (
      tester,
    ) async {
      final factories = <Widget Function(String)>[
        (text) => JobRequestCardWidget(
          request: UserRequirementModel(
            id: '1',
            userName: text,
            category: text,
            jobDetails: text,
            locationLabel: text,
            requestDateDisplay: text,
            status: 'shortlisted',
          ),
        ),
        (text) => HiredCardWidget(
          item: HiredEmployerModel(id: '2', userName: text, jobDetails: text),
        ),
        (text) => CandidateCardWidget(
          candidate: CandidateModel(
            id: '3',
            jobId: '4',
            name: text,
            status: 'rejected',
          ),
          onSave: () {},
        ),
      ];
      for (final create in factories) {
        final badge = find.byType(StatusChip);
        await tester.pumpWidget(_harness(create('Office'), width: width));
        await tester.pumpAndSettle();
        final short = tester.getTopRight(badge).dx;
        final top = tester.getTopRight(badge).dy;

        await tester.pumpWidget(_harness(create(_longText), width: width));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getTopRight(badge).dx, closeTo(short, 0.1));
        expect(tester.getTopRight(badge).dy, closeTo(top, 0.1));
      }
    });
  }
}
