String candidateBookmarkUserId(Map data, {bool savedProfile = false}) {
  String id(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text == 'null' || text == '0' ? '' : text;
  }

  String explicitUserId(Map row) {
    for (final key in ['user_id', 'userId', 'candidate_user_id', 'candidateUserId']) {
      final value = id(row[key]);
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  final seeker = id(data['candidate_user_id'] ?? data['candidateUserId']);
  if (seeker.isNotEmpty) return seeker;

  String nestedUserId(Map row) {
    final user = row['user'];
    if (user is! Map) return '';
    final explicit = explicitUserId(user);
    return explicit.isNotEmpty ? explicit : id(user['id']);
  }

  final user = nestedUserId(data);
  if (user.isNotEmpty) return user;

  for (final key in ['candidate', 'profile', 'item', 'application']) {
    final row = data[key];
    if (row is! Map) continue;
    final explicit = explicitUserId(row);
    if (explicit.isNotEmpty) return explicit;
    final nested = nestedUserId(row);
    if (nested.isNotEmpty) return nested;
  }

  final direct = explicitUserId(data);
  if (direct.isNotEmpty) return direct;

  // Some older responses use candidate_id for the seeker user ID.
  final candidate = id(data['candidate_id'] ?? data['candidateId']);
  if (candidate.isNotEmpty || !savedProfile) return candidate;

  // Some saved lists return flat seeker profiles. A wrapper's ID, or a known
  // bookmark/application record ID, is not a seeker ID.
  if (const ['candidate', 'user', 'profile', 'item', 'application']
      .any((key) => data[key] is Map)) {
    return '';
  }
  final profileId = id(data['id']);
  if (profileId.isEmpty ||
      id(data['full_name'] ?? data['name']).isEmpty ||
      ['bookmark_id', 'saved_candidate_id', 'saved_id', 'application_id']
          .any((key) => id(data[key]) == profileId)) {
    return '';
  }
  return profileId;
}
