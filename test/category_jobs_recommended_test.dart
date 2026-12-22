import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/category_jobs_controller.dart';
import 'package:ohoenokri/app/controllers/recommended_jobs_controller.dart';
import 'package:ohoenokri/app/widgets/job_filter_sheet.dart';

Map<String, dynamic> _job(int id, {String? reason}) => {
  'id': id,
  'title': 'Job $id',
  'category': {'id': 48, 'name': 'मजदूरी'},
  'subcategory': {'id': 73, 'name': 'हेल्पर'},
  if (reason != null) 'recommendation': {'reason': reason, 'score': 80},
};

Map<String, dynamic> _listResponse({
  required List<int> items,
  List<int> recommended = const [],
  int page = 1,
  int lastPage = 1,
  bool seeAll = true,
}) => {
  'success': true,
  'message': 'ok',
  'data': {
    'items': items.map(_job).toList(),
    'pagination': {'current_page': page, 'last_page': lastPage},
    'recommended_jobs': recommended
        .map((id) => _job(id, reason: 'same_role'))
        .toList(),
    if (page == 1)
      'recommended_meta': {
        'based_on': 'हेल्पर',
        'count': recommended.length,
        'see_all_available': seeAll,
      },
  },
};

/// Records requested endpoints and answers via [handler].
class _FakeApi {
  final dynamic Function(String endpoint) handler;
  final List<String> calls = [];

  _FakeApi(this.handler);

  Future<dynamic> call(String endpoint) async {
    calls.add(endpoint);
    return handler(endpoint);
  }
}

Future<CategoryJobsController> _open(
  _FakeApi api,
  Map<String, dynamic> args,
) async {
  final c = Get.put(CategoryJobsController(fetcher: api.call, args: args));
  await c.ready;
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  group('CategoryJobsController recommendations', () {
    test('subcategory with jobs: carousel after the 3rd item', () async {
      final api = _FakeApi(
        (_) => _listResponse(items: [1, 2, 3, 4, 5], recommended: [10, 11]),
      );
      final c = await _open(api, {
        'categoryId': 48,
        'subcategoryId': 73,
        'subcategory': 'हेल्पर',
      });

      expect(api.calls.single, startsWith('/job-categories/73/jobs?page=1'));
      expect(c.jobs.length, 5);
      expect(c.recommendedJobs.map((j) => j.id), [10, 11]);
      expect(c.recommendedJobs.first.recommendation?.reason, 'same_role');
      expect(c.recommendedSectionIndex, 3);
      expect(c.showRecommendedInsteadOfEmpty, isFalse);
      expect(c.canSeeAllRecommended, isTrue);
      expect(c.recommendedMeta.value?.basedOn, 'हेल्पर');
    });

    test('fewer than 3 jobs: carousel goes after the last job', () async {
      final api = _FakeApi(
        (_) => _listResponse(items: [1, 2], recommended: [10]),
      );
      final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});
      expect(c.recommendedSectionIndex, 2);
    });

    test(
      'subcategory with no jobs: recommendations replace empty state',
      () async {
        final api = _FakeApi(
          (_) => _listResponse(items: [], recommended: [10, 11, 12]),
        );
        final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});

        expect(c.jobs, isEmpty);
        expect(c.recommendedSectionIndex, isNull);
        expect(c.showRecommendedInsteadOfEmpty, isTrue);
        expect(c.recommendedJobs.length, 3);
      },
    );

    test('both lists empty: normal empty state', () async {
      final api = _FakeApi((_) => _listResponse(items: []));
      final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});
      expect(c.showRecommendedInsteadOfEmpty, isFalse);
      expect(c.recommendedSectionIndex, isNull);
    });

    test('parent category uses its own id in the path', () async {
      final api = _FakeApi(
        (_) => _listResponse(items: [1, 2, 3, 4], recommended: [10]),
      );
      final c = await _open(api, {'categoryId': 48, 'categoryName': 'मजदूरी'});

      expect(api.calls.single, startsWith('/job-categories/48/jobs?page=1'));
      expect(c.browseId, 48);
      expect(c.recommendedSectionIndex, 3);
    });

    test('page 2 keeps the carousel from page 1', () async {
      final page2 = RegExp(r'[?&]page=2(&|$)');
      final api = _FakeApi((endpoint) {
        if (page2.hasMatch(endpoint)) {
          return _listResponse(items: [6, 7, 8], page: 2, lastPage: 2);
        }
        return _listResponse(
          items: [1, 2, 3, 4, 5],
          recommended: [10, 11],
          lastPage: 2,
        );
      });
      final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});
      expect(c.hasMore.value, isTrue);

      await c.loadMore();

      expect(page2.hasMatch(api.calls.last), isTrue);
      expect(c.jobs.length, 8);
      expect(c.recommendedJobs.map((j) => j.id), [10, 11]);
      expect(c.recommendedMeta.value?.seeAllAvailable, isTrue);
      expect(c.recommendedSectionIndex, 3);
    });

    test(
      'city filter change reloads page 1 and replaces recommendations',
      () async {
        final api = _FakeApi((endpoint) {
          if (endpoint.contains('city_id=7')) {
            return _listResponse(items: [1], recommended: [30]);
          }
          return _listResponse(items: [1, 2, 3, 4], recommended: [10, 11]);
        });
        final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});
        expect(c.recommendedJobs.map((j) => j.id), [10, 11]);

        await c.applyFilters(
          const JobFilterResult(
            cityId: 7,
            localityId: 99,
            localityType: 'tehsil',
          ),
        );

        final last = api.calls.last;
        expect(last, startsWith('/job-categories/73/jobs?page=1'));
        expect(last, contains('city_id=7'));
        expect(last, contains('locality_type=tehsil'));
        expect(last, contains('locality_id=99'));
        expect(c.recommendedJobs.map((j) => j.id), [30]);
        expect(c.hasActiveFilters.value, isTrue);
      },
    );

    test('pull-to-refresh with no recommendations clears stale ones', () async {
      var round = 0;
      final api = _FakeApi((_) {
        round++;
        return round == 1
            ? _listResponse(items: [1, 2, 3], recommended: [10])
            : _listResponse(items: [1, 2, 3]);
      });
      final c = await _open(api, {'categoryId': 48, 'subcategoryId': 73});
      expect(c.recommendedJobs, isNotEmpty);

      await c.fetchJobs(refresh: true);

      expect(c.recommendedJobs, isEmpty);
      expect(c.recommendedSectionIndex, isNull);
    });

    test('All Jobs stays on /jobs/filters without recommendations', () async {
      final api = _FakeApi((_) => _listResponse(items: [1, 2, 3, 4]));
      final c = await _open(api, {'isAllJobs': true, 'title': 'All'});
      expect(api.calls.single, startsWith('/jobs/filters?'));
      expect(c.isCategoryBrowse, isFalse);
      expect(c.recommendedSectionIndex, isNull);
    });
  });

  group('RecommendedJobsController (See all)', () {
    Map<String, dynamic> page(List<int> ids) => {
      'success': true,
      'data': {
        'based_on': {'id': 73, 'name': 'हेल्पर', 'is_parent': false},
        'count': ids.length,
        'jobs': ids.map((id) => _job(id, reason: 'similar_role')).toList(),
      },
    };

    test('loads up to 30 recommendations with location params', () async {
      final api = _FakeApi((_) => page([1, 2, 3]));
      final c = Get.put(
        RecommendedJobsController(
          fetcher: api.call,
          args: {'categoryId': 73, 'basedOn': 'Helper', 'cityId': 7},
        ),
      );
      await c.ready;

      expect(
        api.calls.single,
        '/job-categories/73/recommended-jobs?limit=30&city_id=7',
      );
      expect(c.jobs.map((j) => j.id), [1, 2, 3]);
      expect(c.basedOn.value, 'हेल्पर');
      expect(c.isLoading.value, isFalse);
      expect(c.hasError.value, isFalse);
    });

    test('empty result shows empty state, not error', () async {
      final api = _FakeApi((_) => page([]));
      final c = Get.put(
        RecommendedJobsController(fetcher: api.call, args: {'categoryId': 73}),
      );
      await c.ready;
      expect(c.jobs, isEmpty);
      expect(c.hasError.value, isFalse);
    });

    test('server error sets error state', () async {
      final api = _FakeApi(
        (_) => {
          'success': false,
          'message': 'The limit may not be greater than 30.',
        },
      );
      final c = Get.put(
        RecommendedJobsController(fetcher: api.call, args: {'categoryId': 73}),
      );
      await c.ready;
      expect(c.hasError.value, isTrue);
      expect(c.errorMessage.value, contains('30'));
    });
  });
}
