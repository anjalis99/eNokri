import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ohoenokri/app/controllers/home_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/user_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final storage = await Directory.systemTemp.createTemp('job_badge_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storage.path,
        );
    await GetStorage('GetStorage', storage.path).initStorage;
  });

  tearDown(() async {
    UserStorage().clear();
    await GetStorage().save();
  });

  test('polling never restores a viewed job while its feed is in flight',
      () async {
    _signIn(901);
    final feedStarted = Completer<void>();
    final releaseFeed = Completer<void>();
    var holdFeed = false;
    final client = MockClient((request) async {
      final isFeed = request.url.path.endsWith('/jobs/filters');
      if (isFeed && holdFeed) {
        feedStarted.complete();
        await releaseFeed.future;
      }
      final badge = {
        'new_jobs_count': 1,
        'since': '2026-01-01T00:00:00Z',
      };
      final data = isFeed
          ? {
              'items': [
                {'id': 42, 'cat_id': 6, 'created_at': '2026-01-02T00:00:00Z'},
              ],
            }
          : {'jobs_badge': badge, ...badge};
      return http.Response(jsonEncode({'success': true, 'data': data}), 200);
    });
    addTearDown(client.close);
    final home = HomeController(badgeApi: ApiService.withClient(client));
    await home.fetchHomeJobsBadge();
    expect(home.displayNewJobsCount, 1);
    expect(home.newJobsCountForCategory(6), 1);

    home.markJobViewed(42);
    expect(home.displayNewJobsCount, 0);
    expect(home.newJobsCountForCategory(6), 0);

    holdFeed = true;
    final poll = home.refreshJobsBadgeNow();
    await feedStarted.future;
    final inFlightCount = home.displayNewJobsCount;
    releaseFeed.complete();
    await poll;
    expect(home.displayNewJobsCount, 0);
    expect(home.newJobsCountForCategory(6), 0);
    expect(inFlightCount, 0);

    holdFeed = false;
    for (var cycle = 0; cycle < 6; cycle++) {
      await home.refreshJobsBadgeNow();
      expect(home.displayNewJobsCount, 0);
      expect(home.newJobsCountForCategory(6), 0);
    }
  });

  test('deduplicates jobs across pages and keeps unrelated categories', () async {
    var countRequests = 0;
    var failFeed = false;
    var feedPage = 0;
    final client = MockClient((request) async {
      if (!request.url.path.endsWith('/jobs/filters')) {
        countRequests++;
        return _response({
          'new_jobs_count': 5,
          'since': '2026-01-01T00:00:00Z',
        });
      }
      if (failFeed) return http.Response('{}', 500);
      feedPage = int.parse(request.url.queryParameters['page']!);
      final items = feedPage == 1
          ? [_job(11, 6), _job(12, 6), _job(21, 8)]
          : [_job(12, 6), _job(13, 6), _job(22, 8)];
      return _response({
        'items': items,
        'pagination': {'current_page': feedPage, 'last_page': 2},
      });
    });
    addTearDown(client.close);
    _signIn(902);
    final api = ApiService.withClient(client);
    final home = HomeController(badgeApi: api);
    await Future.wait([
      home.refreshJobsBadgeNow(),
      home.refreshJobsBadgeNow(),
      home.fetchHomeJobsBadge(),
    ]);
    expect(countRequests, 1);
    expect(feedPage, 2);
    expect(home.displayNewJobsCount, 5);
    expect(home.newJobsCountForCategory(6), 3);
    expect(home.newJobsCountForCategory(8), 2);

    home.markJobViewed(11);
    home.markJobViewed(11);
    expect(home.displayNewJobsCount, 4);
    expect(home.newJobsCountForCategory(6), 2);
    expect(home.newJobsCountForCategory(8), 2);
    home.markJobViewed(12);
    home.markJobViewed(13);
    expect(home.displayNewJobsCount, 2);
    expect(home.newJobsCountForCategory(6), 0);
    expect(home.newJobsCountForCategory(8), 2);

    failFeed = true;
    await home.refreshJobsBadgeNow();
    expect(home.displayNewJobsCount, 2);
    final restoredHome = HomeController(badgeApi: api);
    await restoredHome.refreshJobsBadgeNow();
    expect(restoredHome.displayNewJobsCount, 2);
    expect(restoredHome.newJobsCountForCategory(6), 0);

    failFeed = false;
    _signIn(903);
    await restoredHome.refreshJobsBadgeNow();
    expect(restoredHome.displayNewJobsCount, 5);
    expect(restoredHome.newJobsCountForCategory(6), 3);
    _signIn(902);
    await restoredHome.refreshJobsBadgeNow();
    expect(restoredHome.displayNewJobsCount, 2);
    expect(restoredHome.newJobsCountForCategory(8), 2);
  });

  test('merges views with a new publication and rejects an old account response',
      () async {
    final firstFeedStarted = Completer<void>();
    final releaseFirstFeed = Completer<void>();
    var feeds = 0;
    final client = MockClient((request) async {
      if (!request.url.path.endsWith('/jobs/filters')) {
        return _response({
          'new_jobs_count': 2,
          'since': '2026-01-01T00:00:00Z',
        });
      }
      feeds++;
      if (feeds == 1) {
        firstFeedStarted.complete();
        await releaseFirstFeed.future;
        return _response({'items': [_job(31, 6), _job(32, 8)]});
      }
      return _response({'items': [_job(41, 6), _job(42, 8)]});
    });
    addTearDown(client.close);
    _signIn(904);
    final home = HomeController(badgeApi: ApiService.withClient(client));
    final oldAccountRefresh = home.refreshJobsBadgeNow();
    await firstFeedStarted.future;
    home.markJobViewed(31);

    _signIn(905);
    final currentAccountRefresh = home.refreshJobsBadgeNow();
    home.markJobViewed(41);
    await currentAccountRefresh;
    expect(home.isJobUnseen(41), isFalse);
    expect(home.isJobUnseen(42), isTrue);
    expect(home.displayNewJobsCount, 1);
    expect(home.newJobsCountForCategory(8), 1);

    releaseFirstFeed.complete();
    await oldAccountRefresh;
    expect(home.isJobUnseen(32), isFalse);
    expect(home.isJobUnseen(42), isTrue);
    expect(home.displayNewJobsCount, 1);
  });
}

http.Response _response(Map<String, Object> data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);

Map<String, Object> _job(int id, int category) =>
    {'id': id, 'cat_id': category, 'created_at': '2026-01-02T00:00:00Z'};

void _signIn(int userId) {
  UserStorage().saveUser({
    'token': 'fixture-token-$userId',
    'user': {'id': userId},
  });
}
