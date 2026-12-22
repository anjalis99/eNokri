/// Reason sent by the candidate when declining a job or employer response.
String? candidateRejectionReasonFromJson(Map json) {
  final application = json['application'];
  for (final source in [json, if (application is Map) application]) {
    for (final key in const [
      'candidate_rejection_reason',
      'user_rejection_reason',
      'candidate_reject_reason',
      'user_reject_reason',
    ]) {
      final reason = _readReason(source[key]);
      if (reason != null) return reason;
    }

    final messaging = source['messaging'];
    final actor = _readReason(source['rejected_by'])?.toLowerCase();
    final candidateDeclined = const {'candidate', 'user', 'seeker', 'job_seeker'}
            .contains(actor) ||
        [
          source['candidate_response_status'],
          source['user_response_status'],
        ].any(_isCandidateDeclineStatus) ||
        [
          source['application_status'],
          source['status'],
          if (messaging is Map) messaging['state'],
        ].any((value) => const {
          'candidate_rejected', 'user_rejected',
          'candidate_declined', 'user_declined',
        }.contains(_readReason(value)?.toLowerCase().replaceAll('-', '_')));

    for (final reply in [
      source['candidate_action'],
      source['candidate_response'],
      source['user_response'],
      if (messaging is Map) messaging['user_response'],
    ]) {
      if (reply is Map) {
        final explicitReason = _readReason(reply['rejection_reason']) ??
            _readReason(reply['reject_reason']);
        if (explicitReason != null) return explicitReason;
        final declined = candidateDeclined ||
            [reply['status'], reply['action'], reply['type']]
                .any(_isCandidateDeclineStatus);
        if (declined) {
          final reason = _readReason(reply['reason']) ??
              _readReason(reply['message']) ??
              _readReason(reply['text']);
          if (reason != null) return reason;
        }
      } else if (candidateDeclined) {
        final reason = _readReason(reply);
        if (reason != null) return reason;
      }
    }
    if (candidateDeclined) {
      final reason = _readReason(source['rejection_reason']) ??
          _readReason(source['reject_reason']);
      if (reason != null) return reason;
    }
  }
  return null;
}

bool _isCandidateDeclineStatus(Object? value) {
  final status = _readReason(value)?.toLowerCase().replaceAll('-', '_');
  return const {
    'reject', 'rejected', 'decline', 'declined',
    'candidate_rejected', 'user_rejected', 'candidate_declined', 'user_declined',
  }.contains(status);
}

String? _readReason(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
}

/// Reads an explicit rejection message and the reason on a reject action.
String? rejectionReasonFromJson(Map json, {bool allowGenericReason = false}) {
  final application = json['application'];
  final sources = [
    json,
    if (json['employer_action'] case final Map action) action,
    if (application is Map) application,
    if (application is Map && application['employer_action'] is Map)
      application['employer_action'] as Map,
    if (json['actions'] case final Map actions) actions,
    if (json['pivot'] case final Map pivot) pivot,
  ];

  String? read(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
  }

  for (final source in sources) {
    final reason = read(source['employer_rejection_reason']);
    if (reason != null) return reason;
  }
  for (final source in sources) {
    final actor = read(source['rejected_by'])?.toLowerCase();
    if (const {'candidate', 'user', 'seeker', 'job_seeker'}.contains(actor)) {
      continue;
    }
    final reason = read(source['rejection_reason']) ?? read(source['reject_reason']);
    if (reason != null) return reason;
  }
  if (allowGenericReason) {
    for (final source in sources.skip(1)) {
      final reason = read(source['reason']);
      if (reason != null) return reason;
    }
    final actor = read(json['rejected_by'])?.toLowerCase();
    if (!const {'candidate', 'user', 'seeker', 'job_seeker'}.contains(actor)) {
      return read(json['reason']);
    }
  }
  return null;
}
