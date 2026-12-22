import '../models/hired_employer_model.dart';
import '../models/job_model.dart';
import '../models/user_requirement_model.dart';

/// Client-side search for My Jobs tabs (Active, Inactive, Available
/// candidates, Hired staff). Every typed word must appear in some field,
/// so "waiter indore" matches a waiter job in Indore.
class ListSearch {
  ListSearch._();

  static List<String> _words(String query) => query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  static bool matches(String query, Iterable<String?> fields) {
    final words = _words(query);
    if (words.isEmpty) return true;
    final haystack = fields
        .whereType<String>()
        .where((f) => f.trim().isNotEmpty)
        .join(' ')
        .toLowerCase();
    return words.every(haystack.contains);
  }

  static bool job(JobModel j, String query) => matches(query, [
        j.title,
        j.companyName,
        j.category,
        j.categoryTag,
        j.description,
        j.requiredSkillsText,
        j.qualification,
        j.experience,
        j.location,
        j.locationDisplay,
        j.city,
        j.state,
        j.localityName,
        j.jobTypeLabel,
        j.salaryRange,
        j.statusLabel,
        ...j.skills,
        ...j.jobLocations,
      ]);

  static bool request(UserRequirementModel r, String query) => matches(query, [
        r.userName,
        r.categoryLabel,
        r.jobDetails,
        r.contactPhone,
        r.cityName,
        r.stateName,
        r.locationDisplay,
        r.locationLabel,
        r.address,
        r.experienceLabel,
        r.qualification,
        r.bio,
        r.resolvedStatusLabel,
        ...r.skills,
        ...r.categories,
        ...r.preferences,
      ]);

  static bool hired(HiredEmployerModel h, String query) => matches(query, [
        h.userName,
        h.categoryLabel,
        h.jobDetails,
        h.contactPhone,
        h.cityName,
        h.stateName,
        h.locationDisplay,
        h.locationLabel,
        h.address,
        h.experienceLabel,
        h.qualification,
        h.statusLabel,
      ]);

  /// Lists are paginated; while a search is active pull the remaining pages
  /// so results cover everything, not just the first page.
  static Future<void> loadAllPages({
    required bool Function() hasMore,
    required bool Function() isBusy,
    required Future<void> Function() loadMore,
    required bool Function() stillSearching,
    int maxPages = 30,
  }) async {
    var loaded = 0;
    for (var guard = 0; guard < maxPages * 4 && loaded < maxPages; guard++) {
      if (!stillSearching()) return;
      if (isBusy()) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
        continue;
      }
      if (!hasMore()) return;
      await loadMore();
      loaded++;
    }
  }
}
