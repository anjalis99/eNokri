import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/data/job_model.dart';
import 'package:ohoenokri/app/data/job_recommendation.dart';
import 'package:ohoenokri/app/data/jobs_fetcher.dart';
import 'package:ohoenokri/app/data/jobs_query_params.dart';
import 'package:ohoenokri/app/data/jobs_response_parser.dart';
import 'package:ohoenokri/app/services/app_translations.dart';
import 'package:ohoenokri/app/services/localization_service.dart';
import 'package:ohoenokri/app/widgets/recommendation_chip.dart';

Map<String, dynamic> _job(
  int id, {
  Map<String, dynamic>? recommendation,
  String category = 'मजदूरी',
  String subcategory = 'हेल्पर',
}) => {
  'id': id,
  'title': 'Helper $id',
  'cat_id': 48,
  'category': {'id': 48, 'name': category},
  'subcategory': {'id': 73, 'name': subcategory},
  if (recommendation != null) 'recommendation': recommendation,
};

JobModel _recJob(String reason, {String matchedWith = '', String label = ''}) {
  return JobModel.fromJson(
    _job(
      1,
      recommendation: {
        'reason': reason,
        'label': label,
        'matched_with': matchedWith,
        'score': 50,
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('JobModel recommendation fields', () {
    test('normal list item has null recommendation', () {
      final job = JobModel.fromJson(_job(1));
      expect(job.recommendation, isNull);
      expect(job.categoryPath, 'मजदूरी > हेल्पर');
    });

    test('parses typed recommendation', () {
      final job = JobModel.fromJson(
        _job(
          2,
          recommendation: {
            'reason': 'same_role',
            'label': 'Same role in another category',
            'matched_with': 'हेल्पर',
            'score': 100,
          },
        ),
      );
      final rec = job.recommendation!;
      expect(rec.reason, JobRecommendation.sameRole);
      expect(rec.label, 'Same role in another category');
      expect(rec.matchedWith, 'हेल्पर');
      expect(rec.score, 100);
    });

    test('categoryPath skips empty parts', () {
      final job = JobModel.fromJson(_job(3, subcategory: ''));
      expect(job.categoryPath, 'मजदूरी');
    });
  });

  group('JobsResponseParser recommendations', () {
    test('parses recommended_jobs and recommended_meta', () {
      final response = {
        'success': true,
        'data': {
          'items': [_job(1)],
          'recommended_jobs': [
            _job(10, recommendation: {'reason': 'same_role', 'score': 100}),
            _job(11, recommendation: {'reason': 'title_match', 'score': 60}),
          ],
          'recommended_meta': {
            'based_on': 'हेल्पर',
            'count': 8,
            'see_all_available': true,
          },
        },
      };
      final recs = JobsResponseParser.parseRecommended(response);
      expect(recs.map((j) => j.id), [10, 11]);
      expect(recs.first.recommendation?.reason, 'same_role');

      final meta = JobsResponseParser.parseRecommendedMeta(response)!;
      expect(meta.basedOn, 'हेल्पर');
      expect(meta.count, 8);
      expect(meta.seeAllAvailable, isTrue);

      // Main list stays untouched.
      expect(JobsResponseParser.parseItems(response).map((j) => j.id), [1]);
    });

    test('missing recommended_jobs yields empty list and null meta', () {
      final response = {
        'success': true,
        'data': {'items': <dynamic>[]},
      };
      expect(JobsResponseParser.parseRecommended(response), isEmpty);
      expect(JobsResponseParser.parseRecommendedMeta(response), isNull);
    });

    test('parses /recommended-jobs page with based_on object', () {
      final page = JobsResponseParser.parseRecommendedPage({
        'success': true,
        'data': {
          'based_on': {
            'id': 73,
            'name': 'हेल्पर',
            'is_parent': false,
            'cat_id': 48,
            'sub_cat_id': 73,
          },
          'count': 2,
          'jobs': [
            _job(20, recommendation: {'reason': 'similar_role'}),
            _job(21, recommendation: {'reason': 'related_role'}),
          ],
        },
      });
      expect(page.meta.basedOn, 'हेल्पर');
      expect(page.meta.count, 2);
      expect(page.jobs.map((j) => j.id), [20, 21]);
    });
  });

  group('JobsQueryParams category endpoints', () {
    test('subcategory or parent id goes in the path', () {
      const params = JobsQueryParams(page: 1, perPage: 20);
      expect(
        params.toCategoryJobsEndpoint(73),
        '/job-categories/73/jobs?page=1&per_page=20',
      );
      expect(
        params.toCategoryJobsEndpoint(48),
        startsWith('/job-categories/48/jobs?'),
      );
    });

    test('sends location params', () {
      const params = JobsQueryParams(
        cityId: 7,
        localityId: 99,
        localityType: 'tehsil',
        page: 2,
      );
      final endpoint = params.toCategoryJobsEndpoint(73);
      expect(endpoint, contains('page=2'));
      expect(endpoint, contains('city_id=7'));
      expect(endpoint, contains('locality_type=tehsil'));
      expect(endpoint, contains('locality_id=99'));
    });

    test('recommended endpoint clamps limit to 30', () {
      const params = JobsQueryParams(cityId: 7);
      expect(
        params.toRecommendedEndpoint(73, limit: 100),
        '/job-categories/73/recommended-jobs?limit=30&city_id=7',
      );
      expect(
        params.toRecommendedEndpoint(73, limit: 0),
        startsWith('/job-categories/73/recommended-jobs?limit=1'),
      );
    });
  });

  group('JobsFetch.authThenGuest (logged-out user)', () {
    test('falls back to guest GET when the authed call fails', () async {
      final calls = <String>[];
      final response = await JobsFetch.authThenGuest(
        '/job-categories/73/jobs?page=1',
        authGet: (e) async {
          calls.add('auth');
          return {'success': false, 'message': 'Unauthenticated.'};
        },
        guestGet: (e) async {
          calls.add('guest');
          return {
            'success': true,
            'data': {'items': <dynamic>[]},
          };
        },
      );
      expect(calls, ['auth', 'guest']);
      expect(JobsResponseParser.isOk(response), isTrue);
    });

    test('uses authed response when it succeeds', () async {
      final calls = <String>[];
      await JobsFetch.authThenGuest(
        '/x',
        authGet: (e) async {
          calls.add('auth');
          return {'success': true, 'data': <String, dynamic>{}};
        },
        guestGet: (e) async {
          calls.add('guest');
          return null;
        },
      );
      expect(calls, ['auth']);
    });
  });

  group('Recommendation chip + localisation', () {
    setUpAll(() async {
      await LocalizationService().init(language: 'en');
      Get.addTranslations(AppTranslations().keys);
    });

    const keys = [
      'recommended_for_you',
      'recommended_similar_to',
      'no_jobs_in_category_yet',
      'similar_jobs_you_can_apply',
      'rec_reason_same_role',
      'rec_reason_similar_role',
      'rec_reason_title_match',
      'rec_reason_related_role',
      'rec_reason_same_category',
      'recommended_empty_title',
    ];

    test('every new key exists in English and Hindi', () {
      for (final key in keys) {
        expect(LocalizationService.enTranslations[key], isNotNull, reason: key);
        expect(LocalizationService.hiTranslations[key], isNotNull, reason: key);
      }
    });

    test('English chip labels per reason', () {
      Get.locale = const Locale('en');
      expect(RecommendationChip.labelFor(_recJob('same_role')), 'Same job');
      expect(
        RecommendationChip.labelFor(_recJob('similar_role')),
        'Similar job',
      );
      expect(
        RecommendationChip.labelFor(
          _recJob('title_match', matchedWith: 'driver'),
        ),
        'Matches driver',
      );
      expect(RecommendationChip.labelFor(_recJob('related_role')), 'Related');
      expect(
        RecommendationChip.labelFor(_recJob('same_category')),
        'More in मजदूरी',
      );
    });

    test('Hindi chip labels per reason', () {
      Get.locale = const Locale('hi');
      expect(RecommendationChip.labelFor(_recJob('same_role')), 'वही काम');
      expect(
        RecommendationChip.labelFor(
          _recJob('title_match', matchedWith: 'ड्राइवर'),
        ),
        'ड्राइवर से मेल',
      );
      expect(
        RecommendationChip.labelFor(_recJob('same_category')),
        'इसी श्रेणी में और',
      );
      Get.locale = const Locale('en');
    });

    test('unknown reason falls back to server label; none → empty', () {
      expect(
        RecommendationChip.labelFor(
          _recJob('new_reason', label: 'Popular nearby'),
        ),
        'Popular nearby',
      );
      expect(RecommendationChip.labelFor(JobModel.fromJson(_job(5))), '');
    });
  });
}
