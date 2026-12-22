import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/employer/network/api_client.dart';
import 'package:ohoenokri/employer/network/api_exception.dart';
import 'package:ohoenokri/employer/repositories/job_repository.dart';

class _TestJobRepository extends JobRepository {
  _TestJobRepository(this.client);

  @override
  final ApiClient client;
}

class _UpdateClient implements ApiClient {
  _UpdateClient({this.postError, this.response, this.detail, this.nextDetail});

  final ApiException? postError;
  final Object? response;
  final Object? detail;
  final Object? nextDetail;
  int _detailReads = 0;
  final calls = <(String, Object?)>[];

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    calls.add(('GET $path', queryParams));
    return _detailReads++ == 0 ? detail : nextDetail ?? detail;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    calls.add(('POST $path', data));
    if (postError != null) throw postError!;
    return response;
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    calls.add(('PUT $path', data));
    return response;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const payload = {'title': 'Updated job', 'salary_min': 50000};

  test('draft creation reads the persisted state instead of trusting the POST', () async {
    const submitted = {'title': 'Draft job', 'status': 'draft', 'is_active': false};
    const echoedDraft = {'success': true, 'data': {'id': 42, 'status': 'draft'}};
    for (final savedStatus in ['draft', 'active']) {
      final client = _UpdateClient(
        response: echoedDraft,
        detail: {'success': true, 'data': {'id': 42, 'status': savedStatus}},
      );
      final result = await _TestJobRepository(client).createJob(submitted);
      expect(result.data?.postingStatus, savedStatus);
      expect(client.calls.first, ('POST /employer/jobs', submitted));
      expect(client.calls[1].$1, 'GET /employer/jobs/42');
    }
  });

  test('edit accepts a success response without a full job object', () async {
    final client = _UpdateClient(response: {
      'success': true,
      'message': 'Job updated',
      'data': true,
    });
    final result = await _TestJobRepository(client).updateJobById('42', payload);

    expect(result.success, isTrue);
    expect(result.message, 'Job updated');
    expect(client.calls, [('POST /employer/jobs/42/update', payload)]);
  });

  test('edit sends the selected status and reads the saved state', () async {
    final client = _UpdateClient(
      response: {'success': true, 'data': {'job_state': 'active'}},
      detail: {'success': true, 'data': {'id': 42, 'job_state': 'active'}},
    );
    final submitted = {...payload, 'status': 'active'};
    final result = await _TestJobRepository(client).updateJobById('42', submitted);

    expect(client.calls, [
      ('POST /employer/jobs/42/update', submitted),
      ('GET /employer/jobs/42', null),
    ]);
    expect(result.data?.postingStatus, 'active');
    expect(result.data?.title, 'Updated job');
  });

  test('edit confirms draft via GET when update only reports inactive', () async {
    final client = _UpdateClient(
      response: {
        'success': true,
        'data': {'id': 42, 'job_state': 'inactive', 'is_active': false},
      },
      detail: {
        'success': true,
        'data': {'id': 42, 'status': 'draft', 'is_active': 0},
      },
    );
    final submitted = {...payload, 'status': 'draft', 'is_active': false};
    final result = await _TestJobRepository(client).updateJobById('42', submitted);

    expect(result.data?.postingStatus, 'draft');
    expect(client.calls, [
      ('POST /employer/jobs/42/update', submitted),
      ('GET /employer/jobs/42', null),
    ]);
  });

  test('an update acknowledgement cannot turn an active job into a draft locally', () async {
    final client = _UpdateClient(
      response: {'success': true, 'data': true},
      detail: {
        'success': true,
        'data': {
          'job': {'id': 42, 'status': 'active', 'is_active': true},
        },
      },
    );
    final submitted = {...payload, 'status': 'draft', 'is_active': false};
    final result = await _TestJobRepository(client).updateJobById('42', submitted);

    expect(result.data?.postingStatus, 'active');
    expect(client.calls, [
      ('POST /employer/jobs/42/update', submitted),
      ('GET /employer/jobs/42', null),
      ('GET /employer/jobs/42', null),
    ]);
  });

  test('draft echoed by the save is checked against persisted state', () async {
    const draft = {'success': true, 'data': {'status': 'draft', 'is_active': 0}};
    final client = _UpdateClient(
      response: draft,
      detail: {'success': true, 'data': {'id': 42, 'status': 'active'}},
      nextDetail: draft,
    );
    final submitted = {...payload, 'status': 'draft', 'is_active': false};
    final result = await _TestJobRepository(client).updateJobById('42', submitted);

    expect(result.data?.postingStatus, 'draft');
    expect(result.data?.id, '42');
    expect(client.calls, [
      ('POST /employer/jobs/42/update', submitted),
      ('GET /employer/jobs/42', null),
      ('GET /employer/jobs/42', null),
    ]);
  });

  test('draft with active visibility is not accepted as a confirmed change', () async {
    final conflictingResponse = {
      'success': true,
      'data': {'id': 42, 'status': 'draft', 'is_active': 1},
    };
    final client = _UpdateClient(
      response: conflictingResponse,
      detail: conflictingResponse,
    );
    final submitted = {...payload, 'status': 'draft', 'is_active': false};
    final result = await _TestJobRepository(client).updateJobById('42', submitted);

    expect(result.data, isNull);
    expect(client.calls, [
      ('POST /employer/jobs/42/update', submitted),
      ('GET /employer/jobs/42', null),
    ]);
  });

  test('edit retries using PUT when the POST route is unavailable', () async {
    final client = _UpdateClient(
      postError: const ApiException(message: 'Method not allowed', statusCode: 405),
      response: {'success': true},
    );
    final result = await _TestJobRepository(client).updateJobById('42', payload);

    expect(result.success, isTrue);
    expect(client.calls, [
      ('POST /employer/jobs/42/update', payload),
      ('PUT /employer/jobs/42', payload),
    ]);
  });

  test('validation failure does not submit through a second endpoint', () async {
    const error = ApiException(message: 'Invalid category', statusCode: 422);
    final client = _UpdateClient(postError: error);

    await expectLater(
      _TestJobRepository(client).updateJobById('42', payload),
      throwsA(same(error)),
    );
    expect(client.calls, [('POST /employer/jobs/42/update', payload)]);
  });
}
