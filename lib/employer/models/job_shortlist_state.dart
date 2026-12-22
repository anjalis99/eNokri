import 'dart:math' as math;

import 'package:get/get.dart';

import '../utils/candidate_availability.dart';
import '../utils/helpers.dart';

/// Keeps confirmed shortlist actions visible while the job endpoints catch up.
class JobShortlistState {
  JobShortlistState({Future<int?> Function(String jobId)? fetchCardCount})
      : _fetchCardCount = fetchCardCount;

  final Future<int?> Function(String jobId)? _fetchCardCount;
  final _cardCheckedAt = <String, DateTime>{};
  final _cardRequests = <String>{};
  final _detailRevisions = <String, int>{};
  final _confirmed = <String, Map<String, Map<String, dynamic>>>{};
  final _confirmedCounts = <String, int>{}.obs;
  final _detailCounts = <String, int>{}.obs;

  static String applicationId(Map candidate) =>
      (candidate['application_id'] ??
              candidate['applicationId'] ??
              candidate['id'] ??
              '')
          .toString();

  static Map<String, dynamic> asShortlisted(Map candidate) {
    final action = candidate['employer_action'];
    return CandidateAvailability.stripContact({
      ...candidate,
      'status': 'shortlisted',
      'application_status': 'shortlisted',
      'status_tab': 'shortlisted',
      'candidate_tab': 'shortlisted',
      'is_shortlisted': true,
      'status_label': Helpers.statusLabel('shortlisted'),
      'employer_action': {
        if (action is Map) ...action,
        'status': 'shortlisted',
      },
    });
  }

  int countFor(String jobId, int apiCount) {
    final confirmed = _confirmedCounts[jobId] ?? 0;
    final detail = _detailCounts[jobId] ?? 0;
    return math.max(apiCount, math.max(confirmed, detail));
  }

  Future<void> refreshCardCount(String jobId, int listedCount) async {
    final fetch = _fetchCardCount;
    if (fetch == null || jobId.isEmpty || listedCount > 0) return;

    final now = DateTime.now();
    final checked = _cardCheckedAt[jobId];
    if (checked != null && now.difference(checked) < const Duration(minutes: 1)) {
      return;
    }
    if (!_cardRequests.add(jobId)) return;

    _cardCheckedAt[jobId] = now;
    final revision = _detailRevisions[jobId];
    try {
      final count = await fetch(jobId);
      if (count != null && revision == _detailRevisions[jobId]) {
        observeCount(jobId, count);
      }
    } catch (_) {
      // The card can still use its list count and confirmed local actions.
    } finally {
      _cardRequests.remove(jobId);
    }
  }

  void observeCount(String jobId, int count, {bool minimum = false}) {
    _detailRevisions.update(jobId, (value) => value + 1, ifAbsent: () => 1);
    final previous = _detailCounts[jobId] ?? 0;
    final updated = minimum ? math.max(previous, count) : count;
    if (updated != previous) _detailCounts[jobId] = updated;
  }

  void confirm(
    String jobId,
    String appId,
    Map<String, dynamic> candidate, {
    required int currentCount,
  }) {
    if (jobId.isEmpty || appId.isEmpty) return;
    final rows = _confirmed.putIfAbsent(jobId, () => {});
    final wasCounted = rows.containsKey(appId) ||
        Helpers.resolveCandidateStatus(candidate) == 'shortlisted';
    rows[appId] = asShortlisted({...candidate, 'application_id': appId});
    final count = countFor(jobId, currentCount) + (wasCounted ? 0 : 1);
    _confirmedCounts[jobId] = math.max(rows.length, count);
  }

  void rememberShortlisted(String jobId, Iterable<Map<String, dynamic>> rows) {
    for (final row in rows) {
      if (Helpers.resolveCandidateStatus(row) != 'shortlisted') continue;
      final id = applicationId(row);
      if (id.isEmpty) continue;
      final confirmed = _confirmed.putIfAbsent(jobId, () => {});
      confirmed[id] = asShortlisted(row);
      final floor = _confirmedCounts[jobId] ?? 0;
      if (confirmed.length > floor) _confirmedCounts[jobId] = confirmed.length;
    }
  }

  bool hasConfirmed(String jobId, String appId) =>
      _confirmed[jobId]?.containsKey(appId) ?? false;

  void remove(String jobId, String appId) {
    final rows = _confirmed[jobId];
    if (rows == null || rows.remove(appId) == null) return;
    final floor = _confirmedCounts[jobId] ?? 0;
    _confirmedCounts[jobId] = rows.isEmpty
        ? 0
        : math.max(rows.length, floor - 1);
    if (rows.isEmpty) _confirmed.remove(jobId);
  }

  List<Map<String, dynamic>> mergeCandidates(
    String jobId,
    Iterable<Map<String, dynamic>> serverRows, {
    required String tab,
  }) {
    final merged = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final row in serverRows) {
      final id = applicationId(row);
      if (id.isNotEmpty && !seen.add(id)) continue;
      final status = Helpers.resolveCandidateStatus(row, tab: tab);
      if (status == 'hired' || status == 'rejected') {
        remove(jobId, id);
        if (tab != 'shortlisted') merged.add(row);
      } else if (status == 'shortlisted' || hasConfirmed(jobId, id)) {
        merged.add(asShortlisted(row));
      } else {
        merged.add(row);
      }
    }
    if (tab == 'shortlisted') {
      final confirmed = _confirmed[jobId];
      if (confirmed != null) {
        for (final entry in confirmed.entries) {
          if (seen.add(entry.key)) merged.add(entry.value);
        }
      }
    }
    return merged;
  }
}
