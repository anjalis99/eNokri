import 'package:get_storage/get_storage.dart';

/// Persists when the user last browsed jobs and counts newer listings locally.
class UnseenJobsStore {
  static const _kTrackingEnabled = 'jobs_unseen_tracking_enabled';
  static const _kLastSeenAt = 'last_jobs_seen_at';
  static const _kLastSeenJobId = 'last_seen_job_id';
  static const _kHasBrowsedJobs = 'jobs_unseen_has_browsed';

  /// Before the user opens All Jobs, only highlight listings from this window.
  static const recentWindow = Duration(hours: 72);

  final _box = GetStorage();

  bool get isTrackingEnabled => _box.read(_kTrackingEnabled) == true;

  bool get hasBrowsedJobsList => _box.read(_kHasBrowsedJobs) == true;

  DateTime? get lastSeenAt {
    final raw = _box.read(_kLastSeenAt)?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  int get lastSeenJobId {
    final raw = _box.read(_kLastSeenJobId);
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  /// Start tracking without wiping the "new" count.
  /// Seeds last-seen to [recentWindow] ago so recent/new jobs still count.
  void ensureTrackingStarted() {
    if (!isTrackingEnabled) {
      _box.write(_kTrackingEnabled, true);
      final seed =
          DateTime.now().toUtc().subtract(recentWindow).toIso8601String();
      _box.write(_kLastSeenAt, seed);
      _box.write(_kLastSeenJobId, 0);
      return;
    }

    // Migrate silent baseline from older builds (marked max id, never browsed).
    if (!hasBrowsedJobsList && lastSeenJobId > 0) {
      _box.write(_kLastSeenJobId, 0);
      _box.write(
        _kLastSeenAt,
        DateTime.now().toUtc().subtract(recentWindow).toIso8601String(),
      );
    } else if (lastSeenAt == null) {
      _box.write(
        _kLastSeenAt,
        DateTime.now().toUtc().subtract(recentWindow).toIso8601String(),
      );
    }
  }

  void markSeen({required int maxJobId, DateTime? at}) {
    _box.write(_kTrackingEnabled, true);
    _box.write(_kHasBrowsedJobs, true);
    _box.write(_kLastSeenAt, (at ?? DateTime.now()).toUtc().toIso8601String());
    final prev = lastSeenJobId;
    _box.write(_kLastSeenJobId, maxJobId > prev ? maxJobId : prev);
  }

  static int jobIdFromMap(Map<String, dynamic> json) {
    final raw = json['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static DateTime? postedAtFromMap(Map<String, dynamic> json) {
    // Prefer real ISO timestamps from the jobs API.
    for (final key in ['created_at', 'published_at', 'updated_at']) {
      final parsed = _tryParseDate(json[key]);
      if (parsed != null) return parsed;
    }

    final posted = json['posted_at'];
    if (posted is String) {
      final parsed = _tryParseDate(posted);
      if (parsed != null) return parsed;
    } else if (posted is Map) {
      for (final nested in [
        'iso',
        'datetime',
        'timestamp',
        'date_time',
        'full',
        'date',
      ]) {
        final parsed = _tryParseDate(posted[nested]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static DateTime? _tryParseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return null;

    final iso = DateTime.tryParse(text);
    if (iso != null) return iso;

    // "23/05/2026 06:38 AM" or "23/05/2026"
    final slash = RegExp(
      r'^(\d{1,2})/(\d{1,2})/(\d{4})(?:\s+(\d{1,2}):(\d{2})\s*(AM|PM)?)?',
      caseSensitive: false,
    ).firstMatch(text);
    if (slash != null) {
      final day = int.parse(slash.group(1)!);
      final month = int.parse(slash.group(2)!);
      final year = int.parse(slash.group(3)!);
      var hour = int.tryParse(slash.group(4) ?? '') ?? 0;
      final minute = int.tryParse(slash.group(5) ?? '') ?? 0;
      final ampm = slash.group(6)?.toUpperCase();
      if (ampm == 'PM' && hour < 12) hour += 12;
      if (ampm == 'AM' && hour == 12) hour = 0;
      return DateTime(year, month, day, hour, minute);
    }
    return null;
  }

  int countUnseenFromRawItems(List<Map<String, dynamic>> items) {
    ensureTrackingStarted();
    final seenAt = lastSeenAt;
    final seenId = lastSeenJobId;
    if (seenAt == null && seenId <= 0) return 0;

    var count = 0;
    for (final item in items) {
      if (_isUnseen(item, seenAt, seenId)) count++;
    }
    return count;
  }

  int maxJobIdFromItems(List<Map<String, dynamic>> items) {
    var maxId = lastSeenJobId;
    for (final item in items) {
      final id = jobIdFromMap(item);
      if (id > maxId) maxId = id;
    }
    return maxId;
  }

  /// Whether a job (by id / optional posted time) is newer than last browse.
  bool isUnseenJob({required int jobId, DateTime? postedAt}) {
    ensureTrackingStarted();
    final seenId = lastSeenJobId;
    if (seenId > 0 && jobId > seenId) return true;

    final seenAt = lastSeenAt;
    if (seenAt != null && postedAt != null && postedAt.isAfter(seenAt)) {
      return true;
    }
    return false;
  }

  bool isUnseenMap(Map<String, dynamic> item) {
    ensureTrackingStarted();
    return _isUnseen(item, lastSeenAt, lastSeenJobId);
  }

  bool _isUnseen(
    Map<String, dynamic> item,
    DateTime? seenAt,
    int seenId,
  ) {
    final id = jobIdFromMap(item);
    if (seenId > 0 && id > seenId) return true;

    if (seenAt != null) {
      final posted = postedAtFromMap(item);
      if (posted != null && posted.toUtc().isAfter(seenAt.toUtc())) {
        return true;
      }
    }
    return false;
  }
}
