import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/widgets/job_request_card.dart';
import 'package:ohoenokri/app/data/api_config.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/job_request_model.dart';
import 'package:ohoenokri/app/data/job_request_repository.dart';

void main() {
  testWidgets('Shortlisted fits in the badge on a narrow request card', (tester) async {
    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('en'),
      translationsKeys: const {'en': {'status_shortlisted': 'Shortlisted'}},
      home: Scaffold(
        body: SizedBox(
          width: 320,
          child: JobRequestCard(
            request: JobRequestModel.fromJson({
              'category_name': 'Teaching / Education',
              'status': 'shortlisted',
            }),
            statusLabel: 'Shortlisted',
          ),
        ),
      ),
    ));
    final label = tester.renderObject<RenderParagraph>(find.text('Shortlisted'));
    expect(label.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('the same shortlisted status appears in Need Work list and detail', () async {
    final repository = JobRequestRepository(apiService: _Api());
    expect((await repository.fetchMyRequests()).single.status, 'shortlisted');
    expect((await repository.fetchDetail(42))?.status, 'shortlisted');
  });

  test('listing status stays Active until the API reports a decision', () {
    expect(JobRequestModel.fromJson({'status': 'active'}).status, 'active');
    expect(JobRequestModel.fromJson({
      'status': 'active',
      'is_shortlisted': '0',
    }).status, 'active');
  });

  test('hiring takes priority over a retained shortlist flag', () {
    expect(JobRequestModel.fromJson({
      'status': 'active',
      'is_shortlisted': true,
      'employer_action': {'status': 'hired'},
    }).status, 'hired');
  });

  test('explicit shortlist label takes priority over the listing status', () {
    expect(JobRequestModel.fromJson({
      'status': 'active',
      'status_label': 'Shortlisted',
    }).status, 'shortlisted');
  });
}

class _Api implements ApiService {
  @override
  Future<dynamic> getWithAuth(String endpoint) async {
    return {
      'success': true,
      'data': endpoint == ApiConfig.userJobRequirementsEndpoint
          ? {'items': [{'id': 42, 'status': 'active', 'is_shortlisted': true}]}
          : {
              'user_job_requirement': {'id': 42, 'status': 'active'},
              'employer_action': {'action': 'shortlist'},
            },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
