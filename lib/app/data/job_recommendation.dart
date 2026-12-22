/// Why a job appears in "Recommended for you" (from `recommendation` on
/// GET /job-categories/{id}/jobs and /recommended-jobs).
class JobRecommendation {
  static const String sameRole = 'same_role';
  static const String similarRole = 'similar_role';
  static const String titleMatch = 'title_match';
  static const String relatedRole = 'related_role';
  static const String sameCategory = 'same_category';

  final String reason;
  final String label;
  final String matchedWith;
  final int score;

  const JobRecommendation({
    required this.reason,
    this.label = '',
    this.matchedWith = '',
    this.score = 0,
  });

  static JobRecommendation? fromJson(dynamic json) {
    if (json is! Map) return null;
    final reason = json['reason']?.toString().trim() ?? '';
    final label = json['label']?.toString().trim() ?? '';
    if (reason.isEmpty && label.isEmpty) return null;
    final rawScore = json['score'];
    return JobRecommendation(
      reason: reason,
      label: label,
      matchedWith: json['matched_with']?.toString().trim() ?? '',
      score: rawScore is num
          ? rawScore.toInt()
          : int.tryParse(rawScore?.toString() ?? '') ?? 0,
    );
  }
}

/// `recommended_meta` (endpoint 1) or the header of /recommended-jobs.
class RecommendedMeta {
  final String basedOn;
  final int count;
  final bool seeAllAvailable;

  const RecommendedMeta({
    this.basedOn = '',
    this.count = 0,
    this.seeAllAvailable = false,
  });

  static RecommendedMeta? fromJson(dynamic json) {
    if (json is! Map) return null;
    final rawCount = json['count'];
    return RecommendedMeta(
      basedOn: basedOnName(json['based_on']),
      count: rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString() ?? '') ?? 0,
      seeAllAvailable: json['see_all_available'] == true,
    );
  }

  /// `based_on` is a plain name on the list endpoint and a
  /// `{id, name, ...}` object on /recommended-jobs.
  static String basedOnName(dynamic value) {
    if (value is Map) return value['name']?.toString().trim() ?? '';
    return value?.toString().trim() ?? '';
  }
}
