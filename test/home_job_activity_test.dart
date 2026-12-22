import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/data/application_model.dart';
import 'package:ohoenokri/employer/models/home_job_activity.dart';
import 'package:ohoenokri/employer/models/job_model.dart';

void main() {
  test('a confirmed second hire survives stale dashboard snapshots', () {
    final tracker = HomeJobActivityTracker();
    _observe(tracker, JobActivityStage.hired, 1, allowDecrease: false);
    _record(tracker, JobActivityStage.hired);
    expect(tracker.countFor('7', JobActivityStage.hired), 2);

    _observe(tracker, JobActivityStage.hired, 1, allowDecrease: false);
    expect(tracker.countFor('7', JobActivityStage.hired), 2);

    final detailCount = JobModel.hiredCountFromDetail({
      'job': {'hired_count': 1},
      'candidate_tabs': [
        {'key': 'hired', 'count': 2},
      ],
    });
    _observe(tracker, JobActivityStage.hired, detailCount, allowDecrease: false);
    tracker.dismissNext();
    _observe(tracker, JobActivityStage.hired, 1, allowDecrease: false);
    expect(tracker.countFor('7', JobActivityStage.hired), 2);
    expect(tracker.next, isNull);
  });

  test('an auto-refresh that sees a pending hire first does not count it twice', () {
    const stage = JobActivityStage.hired;
    final tracker = HomeJobActivityTracker();
    _observe(tracker, stage, 1, allowDecrease: false);
    final before = tracker.countFor('7', stage);
    _observe(tracker, stage, 2, allowDecrease: false);

    tracker.record(
      jobId: '7',
      jobTitle: 'Sales associate',
      stage: stage,
      applicationId: '42',
      countBeforeAction: before,
    );
    expect(tracker.countFor('7', stage), 2);
    expect(tracker.next?.count, 1);
  });

  test('provider totals grow per stage and do not double count confirmed actions', () {
    final tracker = HomeJobActivityTracker();
    _observe(tracker, JobActivityStage.hired, 2);
    _observe(tracker, JobActivityStage.shortlisted, 1);
    _record(tracker, JobActivityStage.hired);
    _record(tracker, JobActivityStage.shortlisted);

    expect(tracker.countFor('7', JobActivityStage.hired), 3);
    expect(tracker.countFor('7', JobActivityStage.shortlisted), 2);
    expect(tracker.countFor('other', JobActivityStage.hired), 0);

    final restored = _restore(tracker);
    _observe(restored, JobActivityStage.hired, 3);
    _observe(restored, JobActivityStage.shortlisted, 2);
    expect(restored.countFor('7', JobActivityStage.hired), 3);
    expect(restored.countFor('7', JobActivityStage.shortlisted), 2);

    restored.dismissNext();
    _observe(restored, JobActivityStage.hired, 4);
    expect(restored.countFor('7', JobActivityStage.hired), 4);
    expect(restored.countFor('7', JobActivityStage.shortlisted), 2);
  });

  test('employer rejection supersedes earlier statuses and pending banners', () {
    final shortlisted = ApplicationModel.fromJson({
      'id': 1,
      'status': 'shortlisted',
    });
    final rejected = ApplicationModel.fromJson({
      'id': 2,
      'status': 'active',
      'application_status': 'applied',
      'employer_action': {'status': 'rejected'},
    });
    final applications = [shortlisted, rejected];

    expect(
      MyJobsController.selectHomeActivity(applications, {'2': 'applied'}),
      same(rejected),
    );
    expect(
      MyJobsController.selectHomeActivity(applications, {'2': 'rejected'}),
      same(shortlisted),
    );
    expect(
      MyJobsController.selectHomeActivity(
        applications,
        {'1': 'shortlisted', '2': 'rejected'},
      ),
      isNull,
    );
  });

  test('a stale duplicate rejection cannot replace a current status', () {
    final hired = ApplicationModel.fromJson({'id': 2, 'status': 'hired'});
    final stale = ApplicationModel.fromJson({'id': 2, 'status': 'rejected'});

    expect(MyJobsController.selectHomeActivity([hired, stale], {}), same(hired));
    expect(
      MyJobsController.selectHomeActivity([hired, stale], {'2': 'hired'}),
      isNull,
    );
  });

  test('seeker totals count each application once at its latest status', () {
    ApplicationModel application(int id, String status) =>
        ApplicationModel.fromJson({'id': id, 'status': status});

    final existing = [
      application(1, 'hired'),
      application(2, 'hired'),
      application(3, 'shortlisted'),
      application(4, 'shortlisted'),
      application(5, 'applied'),
      application(6, 'rejected'),
    ];
    expect(
      MyJobsController.countHomeActivities(existing),
      {'applied': 1, 'shortlisted': 2, 'hired': 2},
    );
    expect(
      MyJobsController.countHomeActivities([
        application(3, 'hired'),
        ...existing,
        application(7, 'shortlisted'),
      ]),
      {'applied': 1, 'shortlisted': 2, 'hired': 3},
    );
  });

  test('initial counts stay quiet and a dismissed application does not replay', () {
    final tracker = HomeJobActivityTracker();
    expect(_observe(tracker, JobActivityStage.applied, 3), isTrue);
    expect(tracker.next, isNull);

    _observe(tracker, JobActivityStage.applied, 4);
    expect(tracker.next?.jobTitle, 'Sales associate');
    expect(tracker.next?.stage, JobActivityStage.applied);
    expect(tracker.next?.count, 1);
    final popup = tracker.nextForStage(JobActivityStage.applied)!;
    expect(tracker.dismiss(popup), isTrue);
    expect(tracker.dismiss(popup), isFalse);

    final restored = _restore(tracker);
    expect(_observe(restored, JobActivityStage.applied, 4), isFalse);
    expect(restored.next, isNull);
    _observe(restored, JobActivityStage.applied, 6);
    expect(restored.next?.count, 2);
  });

  test('confirmed stages queue once and matching server counts do not replay', () {
    final tracker = HomeJobActivityTracker();
    _observe(tracker, JobActivityStage.shortlisted, 0);
    _observe(tracker, JobActivityStage.hired, 0);

    expect(_record(tracker, JobActivityStage.shortlisted), isTrue);
    expect(_record(tracker, JobActivityStage.shortlisted), isFalse);
    expect(_record(tracker, JobActivityStage.hired), isTrue);
    expect(tracker.next?.stage, JobActivityStage.shortlisted);

    final restored = _restore(tracker);
    expect(restored.next?.stage, JobActivityStage.shortlisted);
    restored.dismissNext();
    expect(restored.next?.stage, JobActivityStage.hired);
    restored.dismissNext();

    _observe(restored, JobActivityStage.shortlisted, 1);
    _observe(restored, JobActivityStage.hired, 1);
    expect(_record(restored, JobActivityStage.hired), isFalse);
    expect(restored.next, isNull);

    _observe(restored, JobActivityStage.hired, 2);
    expect(restored.next?.stage, JobActivityStage.hired);
    expect(restored.next?.count, 1);
  });

  test('a stale lower summary does not replay an acknowledged shortlist', () {
    final tracker = HomeJobActivityTracker();
    _observe(tracker, JobActivityStage.shortlisted, 0);
    _observe(tracker, JobActivityStage.shortlisted, 1);
    tracker.dismissNext();

    expect(
      _observe(tracker, JobActivityStage.shortlisted, 0, allowDecrease: false),
      isFalse,
    );
    expect(_observe(tracker, JobActivityStage.shortlisted, 1), isFalse);
    expect(tracker.next, isNull);
  });
}

HomeJobActivityTracker _restore(HomeJobActivityTracker tracker) =>
    HomeJobActivityTracker(
      jsonDecode(jsonEncode(tracker.toJson())) as Map<String, dynamic>,
    );

bool _observe(
  HomeJobActivityTracker tracker,
  JobActivityStage stage,
  int count, {
  bool allowDecrease = true,
}) => tracker.observe(
  jobId: '7',
  jobTitle: 'Sales associate',
  stage: stage,
  count: count,
  allowDecrease: allowDecrease,
);

bool _record(HomeJobActivityTracker tracker, JobActivityStage stage) =>
    tracker.record(
      jobId: '7',
      jobTitle: 'Sales associate',
      stage: stage,
      applicationId: '42',
    );
