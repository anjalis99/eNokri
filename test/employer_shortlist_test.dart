import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/modules/jobs/job_detail_controller.dart';
import 'package:ohoenokri/employer/repositories/job_repository.dart';
import 'package:ohoenokri/employer/utils/helpers.dart';

void main() {
  test('job card reads legacy shortlist counts even with a zero top-level count', () {
    final job = JobModel.normalizeJobMap({
      'shortlisted_count': 0,
      'candidate_counts': {'shortlisted': '0', 'under_review': '2'},
    });

    expect(JobModel.shortlistedCountFromMap(job), 2);
  });

  test('card lookup reads the shortlist and falls back to legacy rows', () async {
    final repo = _JobDetailsRepository()
      ..legacyRows = [
        {'application_id': '43', 'status': 'under_review'},
      ];

    expect(await repo.getShortlistCount('7'), 1);
    expect(repo.requestedTabs, ['shortlisted', 'under_review']);

    repo.requestedTabs.clear();
    repo.shortlistedRows = [
      {'application_id': '42', 'status': 'shortlisted'},
    ];
    repo.shortlistedTotal = '5';
    expect(await repo.getShortlistCount('7'), 5);
    expect(repo.requestedTabs, ['shortlisted']);
  });

  test('confirmed shortlist survives an empty list and stale count', () async {
    final repo = _JobDetailsRepository();
    final controller = JobDetailsController(jobRepository: repo)..jobId = '7';
    await controller.loadJobDetails();

    controller.recordShortlist('42', controller.candidates.single);
    expect(controller.selectedTab.value, 'shortlisted');
    expect(controller.candidates.single['application_id'], '42');
    expect(controller.shortlists.countFor('7', 0), 1);

    await controller.loadJobDetails(isTabSwitch: true);
    expect(controller.candidates.single['status_tab'], 'shortlisted');
    expect(controller.candidates.single['status_label'], Helpers.statusLabel('shortlisted'));
    expect(controller.jobData.value!['shortlisted_count'], 1);
    expect(controller.shortlists.countFor('other-job', 0), 0);

    repo.shortlistedRows = [
      {'application_id': '42', 'full_name': 'Candidate', 'status': 'shortlisted'},
    ];
    await controller.loadJobDetails(isTabSwitch: true);
    expect(controller.candidates, hasLength(1));
    expect(controller.shortlists.countFor('7', 1), 1);

    repo.shortlistedRows = [
      {'application_id': '42', 'full_name': 'Candidate', 'status': 'hired'},
    ];
    await controller.loadJobDetails(isTabSwitch: true);
    expect(controller.candidates, isEmpty);
    expect(controller.shortlists.countFor('7', 0), 0);
  });

  test('legacy under-review row appears once with a shortlist count', () async {
    final repo = _JobDetailsRepository()
      ..shortlistedRows = [
        {'application_id': '43', 'status': 'under_review', 'status_label': 'Applied'},
      ]
      ..legacyRows = [
        {'application_id': '43', 'status': 'under_review'},
      ];
    final controller = JobDetailsController(jobRepository: repo)
      ..jobId = '7'
      ..selectedTab.value = 'shortlisted';

    await controller.loadJobDetails();

    expect(controller.candidates, hasLength(1));
    expect(controller.candidates.single['status_label'], Helpers.statusLabel('shortlisted'));
    expect(controller.shortlists.countFor('7', 0), 1);
  });
}

class _JobDetailsRepository extends JobRepository {
  List<Map<String, dynamic>> shortlistedRows = [];
  List<Map<String, dynamic>> legacyRows = [];
  final requestedTabs = <String>[];
  String? shortlistedTotal;

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> getJobDetails(
    String jobId, {
    String candidateTab = 'applied',
    int page = 1,
    int perPage = 15,
  }) async {
    requestedTabs.add(candidateTab);
    final rows = switch (candidateTab) {
      'shortlisted' => shortlistedRows,
      'under_review' => legacyRows,
      _ => [
          {'application_id': '42', 'full_name': 'Candidate', 'status': 'applied'},
        ],
    };

    return CommonResponseModel(
      success: true,
      message: '',
      data: {
        'job': {'id': jobId, 'shortlisted_count': 0},
        'candidate_counts': {'shortlisted': '0', 'under_review': '0'},
        'candidates': {
          'items': rows,
          if (candidateTab == 'shortlisted' && shortlistedTotal != null)
            'pagination': {'total': shortlistedTotal},
        },
      },
    );
  }
}
