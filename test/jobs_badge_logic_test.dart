import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/data/job_category_model.dart';
import 'package:ohoenokri/app/data/jobs_badge_model.dart';
import 'package:ohoenokri/app/services/jobs_badge_logic.dart';

void main() {
  group('JobsBadgeLogic', () {
    test('displayCount hides badge when count is zero', () {
      expect(JobsBadgeLogic.displayCount(0, schemaReady: true), 0);
    });

    test('displayCount hides badge when schema is not ready', () {
      expect(JobsBadgeLogic.displayCount(12, schemaReady: false), 0);
    });

    test('displayCount returns positive count when schema ready', () {
      expect(JobsBadgeLogic.displayCount(5, schemaReady: true), 5);
    });

    test('formatLabel caps at 99+', () {
      expect(JobsBadgeLogic.formatLabel(100), '99+');
      expect(JobsBadgeLogic.formatLabel(5), '5');
      expect(JobsBadgeLogic.formatLabel(0), '');
    });

    test('isJobNew compares postedAt against since watermark', () {
      final since = DateTime.parse('2026-09-01T10:30:00+05:30');
      final newer = DateTime.parse('2026-09-02T08:00:00+05:30');
      final older = DateTime.parse('2026-08-30T08:00:00+05:30');

      expect(
        JobsBadgeLogic.isJobNew(postedAt: newer, since: since),
        isTrue,
      );
      expect(
        JobsBadgeLogic.isJobNew(postedAt: older, since: since),
        isFalse,
      );
      expect(
        JobsBadgeLogic.isJobNew(postedAt: since, since: since),
        isTrue,
      );
      expect(
        JobsBadgeLogic.isJobNew(postedAt: null, since: since),
        isFalse,
      );
    });

    test('countByParentCategory groups new jobs by cat_id', () {
      final since = DateTime.parse('2026-09-01T00:00:00Z');
      final counts = JobsBadgeLogic.countByParentCategory(
        since: since,
        items: [
          {
            'id': 1,
            'cat_id': 6,
            'created_at': '2026-09-02T00:00:00Z',
          },
          {
            'id': 2,
            'cat_id': 6,
            'created_at': '2026-09-03T00:00:00Z',
          },
          {
            'id': 3,
            'category': {'id': 8},
            'created_at': '2026-09-02T00:00:00Z',
          },
          {
            'id': 4,
            'cat_id': 6,
            'created_at': '2026-08-01T00:00:00Z',
          },
        ],
        postedAtOf: (json) => DateTime.tryParse(json['created_at'].toString()),
      );

      expect(counts[6], 2);
      expect(counts[8], 1);
      expect(counts.containsKey(9), isFalse);
    });

    test('resolveHomeCategoryId prefers earlier duplicate shop category', () {
      final cats = [
        JobCategory(
          id: 46,
          name: 'Shop',
          slug: 'shop-showroom',
          subcategories: const [],
        ),
        JobCategory(
          id: 2,
          name: 'Shops',
          slug: 'shops-showrooms',
          subcategories: const [],
        ),
      ];
      expect(
        JobsBadgeLogic.resolveHomeCategoryId(
          categoryId: 2,
          slug: 'shops-showrooms',
          homeCategories: cats,
        ),
        46,
      );
    });
  });

  group('JobsBadgeData', () {
    test('fromHomeResponse parses nested jobs_badge', () {
      final badge = JobsBadgeData.fromHomeResponse({
        'success': true,
        'data': {
          'jobs_badge': {
            'new_jobs_count': 5,
            'last_jobs_seen_at': '2026-09-01T10:30:00+05:30',
            'since': '2026-09-01T10:30:00+05:30',
            'schema_ready': true,
          },
        },
      });

      expect(badge, isNotNull);
      expect(badge!.newJobsCount, 5);
      expect(badge.schemaReady, isTrue);
      expect(badge.since, isNotNull);
    });

    test('fromCountResponse parses mark-seen payload', () {
      final badge = JobsBadgeData.fromCountResponse({
        'success': true,
        'data': {
          'new_jobs_count': 0,
          'last_jobs_seen_at': '2026-09-02T12:00:00+05:30',
          'schema_ready': true,
        },
      });

      expect(badge, isNotNull);
      expect(badge!.newJobsCount, 0);
    });

    test('fromCountResponse handles schema_ready false', () {
      final badge = JobsBadgeData.fromCountResponse({
        'success': false,
        'data': {
          'new_jobs_count': 8,
          'schema_ready': false,
        },
      });

      expect(badge, isNotNull);
      expect(badge!.schemaReady, isFalse);
      expect(badge.newJobsCount, 8);
    });

    test('fromProfileUser reads profile fallback fields', () {
      final badge = JobsBadgeData.fromProfileUser({
        'new_jobs_count': 3,
        'jobs_badge_schema_ready': true,
        'last_jobs_seen_at': null,
      });

      expect(badge, isNotNull);
      expect(badge!.newJobsCount, 3);
    });
  });
}
