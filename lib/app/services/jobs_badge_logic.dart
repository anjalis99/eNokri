import '../data/job_category_model.dart';

/// Pure helpers for new-jobs badge display and per-job NEW styling.
class JobsBadgeLogic {
  JobsBadgeLogic._();

  /// Hide badge when schema is not ready or count is zero.
  static int displayCount(int newJobsCount, {required bool schemaReady}) {
    if (!schemaReady) return 0;
    if (newJobsCount <= 0) return 0;
    return newJobsCount;
  }

  static String formatLabel(int count) {
    if (count <= 0) return '';
    return count > 99 ? '99+' : '$count';
  }

  /// True when [postedAt] is after the server [since] watermark.
  static bool isJobNew({
    required DateTime? postedAt,
    required DateTime? since,
  }) {
    if (postedAt == null || since == null) return false;
    // Inclusive — server may count jobs at the same instant as [since].
    return !postedAt.toUtc().isBefore(since.toUtc());
  }

  /// Parent category id from a raw job list item (`cat_id` / `category.id`).
  static int? parentCategoryIdFromMap(Map<String, dynamic> json) {
    int? asInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value > 0 ? value : null;
      if (value is num) {
        final n = value.toInt();
        return n > 0 ? n : null;
      }
      final parsed = int.tryParse(value.toString());
      if (parsed == null || parsed <= 0) return null;
      return parsed;
    }

    final direct = asInt(json['cat_id']) ??
        asInt(json['job_category_id']) ??
        asInt(json['parent_category_id']) ??
        asInt(json['category_id']);
    if (direct != null) return direct;

    final category = json['category'];
    if (category is Map) {
      return asInt(category['id']);
    }
    final subcategory = json['subcategory'];
    if (subcategory is Map) {
      return asInt(subcategory['job_category_id']);
    }
    return null;
  }

  static String? categorySlugFromMap(Map<String, dynamic> json) {
    final category = json['category'];
    if (category is Map) {
      final slug = category['slug']?.toString().trim();
      if (slug != null && slug.isNotEmpty) return slug;
    }
    final slug = json['category_slug']?.toString().trim();
    if (slug != null && slug.isNotEmpty) return slug;
    return null;
  }

  /// Maps API category ids onto the home-grid category when duplicates exist
  /// (e.g. `shops-showrooms` id=2 vs `shop-showroom` id=46).
  static int resolveHomeCategoryId({
    required int categoryId,
    String? slug,
    required List<JobCategory> homeCategories,
  }) {
    if (homeCategories.isEmpty) return categoryId;

    final exactIndex = homeCategories.indexWhere((c) => c.id == categoryId);
    final related = <JobCategory>[];

    for (final cat in homeCategories) {
      if (cat.id == categoryId) {
        related.add(cat);
        continue;
      }
      if (slug != null &&
          slug.isNotEmpty &&
          slugsRelated(cat.slug, slug)) {
        related.add(cat);
        continue;
      }
      if (exactIndex >= 0 &&
          slugsRelated(cat.slug, homeCategories[exactIndex].slug)) {
        related.add(cat);
      }
    }

    if (related.isEmpty) return categoryId;
    // Prefer the earliest home-grid tile (admin sort_order).
    return related.first.id;
  }

  static bool slugsRelated(String a, String b) {
    final ta = _slugTokens(a);
    final tb = _slugTokens(b);
    if (ta.isEmpty || tb.isEmpty) return false;
    if (ta.join() == tb.join()) return true;
    final shared = ta.intersection(tb);
    if (shared.length >= 2) return true;
    // Single strong token match (shop/factory/hotel/…).
    if (shared.length == 1) {
      final token = shared.first;
      return token.length >= 4;
    }
    return false;
  }

  static Set<String> _slugTokens(String slug) {
    return slug
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .map((t) => t.endsWith('s') && t.length > 3 ? t.substring(0, t.length - 1) : t)
        .toSet();
  }

  /// Counts new jobs per home category using [since] watermark.
  ///
  /// When [since] is null, takes the [fallbackTake] newest jobs instead.
  /// Jobs in [excludeJobIds] (already viewed/applied) are skipped.
  static Map<int, int> countByParentCategory({
    required List<Map<String, dynamic>> items,
    DateTime? since,
    int? fallbackTake,
    List<JobCategory> homeCategories = const [],
    Set<int> excludeJobIds = const {},
    DateTime? Function(Map<String, dynamic> json)? postedAtOf,
    int Function(Map<String, dynamic> json)? jobIdOf,
  }) {
    final dated = <({Map<String, dynamic> item, DateTime? postedAt})>[];
    for (final item in items) {
      dated.add((item: item, postedAt: postedAtOf?.call(item)));
    }

    List<Map<String, dynamic>> selected;
    if (since != null) {
      selected = dated
          .where(
            (e) =>
                e.postedAt != null &&
                isJobNew(postedAt: e.postedAt, since: since),
          )
          .map((e) => e.item)
          .toList();
    } else {
      dated.sort((a, b) {
        final da = a.postedAt;
        final db = b.postedAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
      final take = (fallbackTake ?? 0).clamp(0, dated.length);
      selected = dated.take(take).map((e) => e.item).toList();
    }

    final counts = <int, int>{};
    for (final item in selected) {
      final jobId = jobIdOf?.call(item) ??
          int.tryParse(item['id']?.toString() ?? '') ??
          0;
      if (jobId > 0 && excludeJobIds.contains(jobId)) continue;

      final rawId = parentCategoryIdFromMap(item);
      if (rawId == null) continue;
      final homeId = resolveHomeCategoryId(
        categoryId: rawId,
        slug: categorySlugFromMap(item),
        homeCategories: homeCategories,
      );
      counts[homeId] = (counts[homeId] ?? 0) + 1;
    }
    return counts;
  }
}
