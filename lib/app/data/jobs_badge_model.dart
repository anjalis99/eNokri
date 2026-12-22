/// Server-backed new jobs badge payload from GET /home, GET /jobs/new-count,
/// POST /jobs/mark-seen, or profile fields.
class JobsBadgeData {
  final int newJobsCount;
  final DateTime? lastJobsSeenAt;
  final DateTime? since;
  final bool schemaReady;
  /// Optional server breakdown: parent category id → new jobs count.
  final Map<int, int> byCategory;

  const JobsBadgeData({
    required this.newJobsCount,
    this.lastJobsSeenAt,
    this.since,
    this.schemaReady = true,
    this.byCategory = const {},
  });

  static const empty = JobsBadgeData(newJobsCount: 0, schemaReady: true);

  /// GET /home — `data.jobs_badge` or top-level `jobs_badge`.
  static JobsBadgeData? fromHomeResponse(dynamic response) {
    if (response is! Map) return null;
    final root = Map<String, dynamic>.from(response);
    if (root['success'] == false) return _unavailableBadge(root['data']);

    final data = root['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final badge = map['jobs_badge'];
      if (badge is Map) {
        return _fromMap(Map<String, dynamic>.from(badge));
      }
      return _fromMap(map);
    }

    final badge = root['jobs_badge'];
    if (badge is Map) {
      return _fromMap(Map<String, dynamic>.from(badge));
    }
    return null;
  }

  /// GET /jobs/new-count, POST /jobs/mark-seen, or profile user object.
  static JobsBadgeData? fromCountResponse(dynamic response) {
    if (response is! Map) return null;
    final root = Map<String, dynamic>.from(response);

    if (root['success'] == false) {
      return _unavailableBadge(root['data']) ?? _unavailableBadge(root);
    }

    if (root.containsKey('new_jobs_count') ||
        root.containsKey('jobs_badge_schema_ready')) {
      return _fromMap(root);
    }

    final data = root['data'];
    if (data is Map) {
      return _fromMap(Map<String, dynamic>.from(data));
    }
    return null;
  }

  static JobsBadgeData? fromProfileUser(Map<String, dynamic> user) {
    if (!user.containsKey('new_jobs_count') &&
        !user.containsKey('jobs_badge_schema_ready')) {
      return null;
    }
    return _fromMap(user);
  }

  static JobsBadgeData? _unavailableBadge(dynamic value) {
    if (value is! Map) return null;
    final badge = _fromMap(Map<String, dynamic>.from(value));
    return badge?.schemaReady == false ? badge : null;
  }

  static JobsBadgeData? _fromMap(Map<String, dynamic> map) {
    final schemaReady = _readBool(
      map['schema_ready'] ?? map['jobs_badge_schema_ready'],
      defaultValue: true,
    );

    final countRaw = map['new_jobs_count'];
    final count = countRaw is num && countRaw.isFinite
        ? countRaw.toInt()
        : int.tryParse(countRaw?.toString() ?? '');
    if (schemaReady && count == null) return null;

    return JobsBadgeData(
      newJobsCount: count == null || count < 0 ? 0 : count,
      lastJobsSeenAt: _parseDate(map['last_jobs_seen_at']),
      since: _parseDate(map['since']),
      schemaReady: schemaReady,
      byCategory: _parseByCategory(map),
    );
  }

  static Map<int, int> _parseByCategory(Map<String, dynamic> map) {
    final raw = map['by_category'] ??
        map['category_counts'] ??
        map['new_jobs_by_category'];
    if (raw is! Map) return const {};

    final out = <int, int>{};
    raw.forEach((key, value) {
      final id = int.tryParse(key.toString());
      if (id == null || id <= 0) return;
      final count = value is num
          ? value.toInt()
          : int.tryParse(value?.toString() ?? '') ?? 0;
      if (count > 0) out[id] = count;
    });
    return out;
  }

  static bool _readBool(dynamic value, {required bool defaultValue}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    final text = value.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return defaultValue;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return null;
    return DateTime.tryParse(text);
  }
}
