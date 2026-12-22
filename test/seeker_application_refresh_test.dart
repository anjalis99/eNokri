import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/user_storage.dart';

void main() {
  test('a push during a fetch queues one fresh snapshot after it', () async {
    final api = _ApplicationApi();
    final jobs = MyJobsController(apiService: api, storage: _SignedInUser());

    final initial = jobs.fetchApplications(silent: true);
    expect(api.requests, hasLength(1));
    final pushed = jobs.fetchApplications(silent: true, afterCurrent: true);
    expect(
      jobs.fetchApplications(silent: true, afterCurrent: true),
      same(pushed),
    );
    expect(jobs.fetchApplications(silent: true), same(initial));
    expect(api.requests, hasLength(1));

    api.requests.first.complete(_applications('applied'));
    await initial;
    expect(api.requests, hasLength(2));
    api.requests.last.complete(_applications('shortlisted'));
    await pushed;

    expect(jobs.nextHomeActivity?.id, 2);
    expect(jobs.nextHomeActivity?.status, 'shortlisted');
    expect(jobs.isLoading.value, isFalse);
  });

  test('a new shortlist, hire, or rejection takes priority over old alerts',
      () async {
    final api = _ApplicationApi();
    final jobs = MyJobsController(apiService: api, storage: _SignedInUser());

    Future<void> serve(String status) async {
      final refresh = jobs.fetchApplications(silent: true);
      api.requests.last.complete(_applications(status));
      await refresh;
    }

    await serve('applied');
    expect(jobs.nextHomeActivity?.id, 1);
    expect(jobs.nextOutcomePopup, isNull);
    for (final status in ['shortlisted', 'hired', 'rejected']) {
      await serve(status);
      expect(jobs.nextHomeActivity?.id, 2);
      expect(jobs.nextHomeActivity?.status, status);
      final popup = jobs.nextOutcomePopup!;
      expect(popup.id, 2);
      expect(popup.status, status);
      expect(jobs.markOutcomePopupShown(popup), isTrue);
      expect(jobs.markOutcomePopupShown(popup), isFalse);
      await serve(status);
      expect(jobs.nextHomeActivity?.id, 2);
      expect(jobs.nextOutcomePopup, isNull);
    }
  });

  test('a queued refresh does not run after sign-out', () async {
    final api = _ApplicationApi();
    final storage = _SignedInUser();
    final jobs = MyJobsController(apiService: api, storage: storage);

    final initial = jobs.fetchApplications(silent: true);
    final pushed = jobs.fetchApplications(silent: true, afterCurrent: true);
    storage.isLoggedIn = false;

    api.requests.single.complete(_applications('rejected'));
    await Future.wait([initial, pushed]);
    expect(api.requests, hasLength(1));
    expect(jobs.applications, isEmpty);
  });
}

Map<String, dynamic> _applications(String status) => {
  'success': true,
  'data': {
    'items': [
      {'id': 1, 'status': 'rejected'},
      {'id': 2, 'status': status},
    ],
  },
};

class _ApplicationApi implements ApiService {
  final requests = <Completer<dynamic>>[];

  @override
  Future<dynamic> getWithAuth(String endpoint) {
    final request = Completer<dynamic>();
    requests.add(request);
    return request.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SignedInUser implements UserStorage {
  @override
  bool isLoggedIn = true;

  @override
  String get token => 'test-session';

  @override
  String get userId => '7';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
