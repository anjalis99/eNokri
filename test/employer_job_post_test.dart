import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/modules/jobs/jobs_controller.dart';
import 'package:ohoenokri/employer/network/api_client.dart';
import 'package:ohoenokri/employer/repositories/job_repository.dart';

void main() {
  const posted = JobModel(id: '42', companyId: '8', title: 'Manager');

  tearDown(Get.reset);

  test('edit job reads nested and flat subcategories and audience aliases', () {
    final job = JobModel.fromJson({
      'id': 42,
      'category': {'id': 7, 'name': 'Legal'},
      'sub_category': {'id': '12', 'name': 'Legal assistant'},
      'target_audience': 'General',
    });
    expect(job.catId, 7);
    expect(job.subCatId, 12);
    expect(job.targetUserType, 'uneducated');
    expect(JobModel.subcategoryIdFrom({'subcategory_id': '13'}), 13);
    expect(JobModel.audienceFrom({'target_user_type': 'both'}), 'both');
    expect(JobModel.audienceFrom({'target_user_type': 'educated'}), 'educated');
    expect(JobModel.audienceFrom({}), isNull);
  });

  testWidgets('a stale inactive response cannot overwrite a new active job',
      (tester) async {
    final repository = _ListRepository();
    final controller = Get.put(JobsController(repository: repository));
    repository.requests.single.response.complete(_page([], active: 3));
    await tester.pump();

    controller.setStatus('inactive');
    controller.searchCtrl.text = 'old search';
    controller.showSavedJob(status: 'active', createdJob: posted);

    expect(repository.requests.map((request) => request.tab),
        ['active', 'inactive', 'active']);
    expect(repository.requests.last.search, isEmpty);
    expect(controller.pendingJobsSubTab, 0);
    expect(controller.jobs.single.id, posted.id);

    repository.requests.last.response.complete(_page([posted]));
    await tester.pump();
    repository.requests[1].response.complete(_page([], active: 0));
    await tester.pump();

    expect(controller.selectedStatus, 'active');
    expect(controller.jobs.single.id, posted.id);
    expect(controller.activeCount.value, 3);
  });

  testWidgets('a stale list is retried without losing the created job',
      (tester) async {
    final repository = _ListRepository();
    final controller = Get.put(JobsController(repository: repository));
    repository.requests.single.response.complete(_page([], active: 0));
    await tester.pump();
    controller.showSavedJob(status: 'active', createdJob: posted);

    repository.requests.last.response.complete(_page([], active: 0));
    await tester.pump();
    expect(controller.jobs.single.id, posted.id);
    expect(controller.activeCount.value, 1);

    await tester.pump(const Duration(milliseconds: 700));
    expect(repository.requests.length, 3);
    repository.requests.last.response.complete(_page([posted], active: 1));
    await tester.pump();
    expect(controller.jobs.map((job) => job.id), [posted.id]);
    expect(controller.activeCount.value, 1);
  });

  testWidgets('a saved draft refreshes and opens the Drafts tab',
      (tester) async {
    const draft = JobModel(
      id: '43',
      companyId: '8',
      title: 'Draft',
      status: 'draft',
      isActive: false,
    );
    final repository = _ListRepository();
    final controller = Get.put(JobsController(repository: repository));

    controller.showSavedJob(status: 'draft', createdJob: draft);
    expect(controller.pendingJobsSubTab, JobsController.draftSubTab);
    expect(repository.requests.last.tab, 'draft');

    repository.requests.last.response.complete(_page([draft, posted]));
    repository.requests.first.response.complete(_page([posted], active: 1));
    await tester.pump();
    expect(controller.jobs.single.id, draft.id);
    expect(controller.inactiveCount.value, 0);

    final refresh = controller.loadJobs();
    expect(repository.requests.last.tab, 'draft');
    repository.requests.last.response.complete(_page([draft]));
    await refresh;
    expect(controller.jobs.single.id, draft.id);

    controller.setStatus('inactive');
    final inactive = JobModel.fromJson({'id': 44, 'status': 'inactive'});
    repository.requests.last.response.complete(_page([draft, inactive]));
    await tester.pump();
    expect(controller.jobs.single.id, inactive.id);
  });

  testWidgets('activation retries when the active list still has the draft', (
    tester,
  ) async {
    final repository = _ListRepository();
    final controller = Get.put(JobsController(repository: repository));
    repository.requests.single.response.complete(_page([posted]));
    await tester.pump();

    controller.setStatus('draft');
    final draft = JobModel.fromJson({
      'id': 43,
      'status': 'draft',
      'job_state': 'inactive',
    });
    repository.requests.last.response.complete(_page([draft]));
    await tester.pump();
    expect(controller.jobs.single.postingStatus, 'draft');

    controller.showSavedJob(status: 'active', savedJobId: draft.id);
    repository.requests.last.response.complete(_page([posted, draft]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(repository.requests.map((request) => request.tab),
        ['active', 'draft', 'active', 'active']);

    final activated = JobModel.fromJson({'id': 43, 'status': 'active'});
    repository.requests.last.response.complete(_page([posted, activated]));
    await tester.pump();
    expect(controller.selectedStatus, 'active');
    expect(controller.jobs.last.id, draft.id);
    expect(controller.jobs.last.postingStatus, 'active');
  });

  test('a draft remains a draft when the API also sends an inactive flag', () {
    final statusShapes = [
      {'status': ' Draft ', 'job_state': 'inactive', 'is_active': false},
      {
        'job_state': 'draft',
        'is_active': false,
        'number_of_openings': 2,
        'remaining_openings': 0,
      },
    ];
    for (final shape in statusShapes) {
      final job = JobModel.fromJson(shape);
      expect(job.postingStatus, 'draft');
      expect(job.isActive, isFalse);
      expect(JobModel.postingStatusFromMap(shape), 'draft');
    }
  });

  test('create accepts a nested or partial saved job and keeps its real ID',
      () async {
    final repository = _ApiRepository({
      'success': true,
      'data': {
        'job': {'job_id': 42, 'job_state': 'active'},
      },
    });
    final result = await repository.createJob({
      'title': 'Manager',
      'status': 'active',
      'required_skills': 'Hiring, Coaching',
    });
    expect(result.success, isTrue);
    expect(result.data!.id, '42');
    expect(result.data!.title, 'Manager');
    expect(result.data!.skills, ['Hiring', 'Coaching']);
    expect(result.data!.isActive, isTrue);
  });

  test('create preserves server status and accepts an acknowledgement',
      () async {
    final draft = await _ApiRepository({
      'success': true,
      'data': {'id': 43, 'job_state': 'inactive'},
    }).createJob({'title': 'Manager', 'status': 'active'});
    final acknowledgement = await _ApiRepository({
      'success': true,
      'data': true,
    }).createJob({'title': 'Manager'});

    expect(draft.data!.isActive, isFalse);
    expect(acknowledgement.success, isTrue);
    expect(acknowledgement.data, isNull);
  });
}

PaginatedResponseModel<JobModel> _page(List<JobModel> jobs, {int? active}) {
  return PaginatedResponseModel(
    success: true,
    message: '',
    data: jobs,
    currentPage: 1,
    totalPages: 1,
    totalCount: jobs.length,
    extra: {'active': active},
  );
}

class _ListRepository extends JobRepository {
  final requests = <({
    String? tab,
    String? search,
    Completer<PaginatedResponseModel<JobModel>> response,
  })>[];

  @override
  Future<PaginatedResponseModel<JobModel>> getJobs({
    int page = 1,
    String? tab,
    String? search,
    int? cityId,
    int perPage = 15,
  }) {
    final response = Completer<PaginatedResponseModel<JobModel>>();
    requests.add((tab: tab, search: search, response: response));
    return response.future;
  }
}

class _ApiRepository extends JobRepository {
  _ApiRepository(Object response) : client = _PostClient(response);

  @override
  final ApiClient client;
}

class _PostClient implements ApiClient {
  _PostClient(this.response);

  final Object response;

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async =>
      response;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
