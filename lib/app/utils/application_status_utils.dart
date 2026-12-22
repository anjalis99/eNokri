/// Parses seeker-facing application / job-request status from mixed API shapes.
class ApplicationStatusUtils {
  ApplicationStatusUtils._();

  static String text(dynamic value) {
    if (value == null) return '';
    if (value is Map) {
      final map = Map<dynamic, dynamic>.from(value);
      for (final key in ['status', 'value', 'key', 'code', 'label', 'name']) {
        final nested = text(map[key]);
        if (nested.isNotEmpty) return nested;
      }
      return '';
    }
    final s = value.toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '';
    return s;
  }

  /// Canonical: applied | shortlisted | hired | rejected | reviewed | active | cancelled | fulfilled
  static String normalize(String raw) {
    final lower = raw.toLowerCase().trim().replaceAll('-', '_');
    if (lower.isEmpty) return '';
    if (lower.contains('shortlist')) return 'shortlisted';
    if (lower.contains('hire') || lower == 'selected') return 'hired';
    if (lower.contains('reject')) return 'rejected';
    if (lower.contains('review')) return 'reviewed';
    if (lower.contains('cancel')) return 'cancelled';
    if (lower.contains('fulfil') ||
        lower == 'completed' ||
        lower == 'closed') {
      return 'fulfilled';
    }
    if (lower == 'applied' ||
        lower == 'apply' ||
        lower == 'submitted' ||
        lower == 'new') {
      return 'applied';
    }
    if (lower == 'active' || lower == 'pending' || lower == 'open') {
      return 'active';
    }
    return lower;
  }

  static bool isUserApplicationStatus(String status) {
    final n = normalize(status);
    return n == 'applied' ||
        n == 'shortlisted' ||
        n == 'hired' ||
        n == 'rejected' ||
        n == 'reviewed';
  }

  /// Need Work requests carry a listing status and a separate employer decision.
  static ({String status, String label}) fromJobRequest(Map<String, dynamic> json) {
    final parsed = fromJson(json);
    const outcomes = {'shortlisted', 'hired', 'rejected', 'cancelled', 'fulfilled'};
    const terminal = {'hired', 'rejected', 'cancelled', 'fulfilled'};
    final aliases = [
      json['status'],
      json['requirement_status'],
      json['shortlist_status'],
      json['status_label'],
      json['status_display'],
      if (json['employer_action'] case final Map action) action['action'],
    ].map((value) => normalize(text(value))).toList();

    if (terminal.contains(parsed.status)) return parsed;
    for (final status in aliases) {
      if (terminal.contains(status)) return (status: status, label: '');
    }

    if (parsed.status == 'shortlisted') return parsed;
    if (normalize(text(json['status'])) == 'shortlisted' ||
        aliases.contains('shortlisted') ||
        [json['is_shortlisted'], json['shortlisted']].any(
          (flag) => const {'1', 'true'}.contains(text(flag).toLowerCase()),
        ) ||
        DateTime.tryParse(text(json['shortlisted_at'])) != null) {
      return (status: 'shortlisted', label: '');
    }
    if (parsed.status.isEmpty) {
      for (final status in aliases) {
        if (outcomes.contains(status) || status == 'active') {
          return (status: status, label: '');
        }
      }
    }
    return parsed;
  }

  /// Prefer employer action (shortlisted/hired) over listing status (active).
  static ({String status, String label}) fromJson(Map<String, dynamic> json) {
    String? actionStatus;
    String? actionLabel;
    final employerAction = json['employer_action'];
    if (employerAction is Map) {
      actionStatus = text(employerAction['status']);
      actionLabel =
          text(employerAction['status_label'] ?? employerAction['label']);
    } else {
      actionStatus = text(employerAction);
    }

    final candidates = <dynamic>[
      actionStatus,
      json['application_status'],
      json['user_application_status'],
      json['my_application_status'],
      json['employer_status'],
      json['hire_status'],
      json['action_status'],
      json['status_tab'],
      if (json['application'] is Map) (json['application'] as Map)['status'],
      if (json['actions'] is Map) (json['actions'] as Map)['status'],
      if (json['pivot'] is Map) (json['pivot'] as Map)['status'],
      json['status'],
    ];

    const preferred = {
      'shortlisted',
      'hired',
      'rejected',
      'applied',
      'reviewed',
      'cancelled',
      'fulfilled',
    };

    String resolved = '';
    String fallback = '';
    for (final raw in candidates) {
      final n = normalize(text(raw));
      if (n.isEmpty) continue;
      if (preferred.contains(n)) {
        resolved = n;
        break;
      }
      if (fallback.isEmpty) fallback = n;
    }
    if (resolved.isEmpty) resolved = fallback;

    final labelCandidates = <dynamic>[
      actionLabel,
      json['application_status_label'],
      json['status_label'],
      json['status_display'],
    ];
    var label = '';
    for (final raw in labelCandidates) {
      final s = text(raw);
      if (s.isEmpty) continue;
      final n = normalize(s);
      if (n == 'active' &&
          (resolved == 'shortlisted' ||
              resolved == 'hired' ||
              resolved == 'rejected' ||
              resolved == 'applied')) {
        continue;
      }
      label = s;
      break;
    }

    if (label.isEmpty) {
      // Keep display aliases without changing the status used for permissions.
      for (final raw in candidates) {
        final alias = text(raw).toLowerCase();
        if (normalize(alias) != resolved) continue;
        if (alias == 'pending' || alias == 'selected') label = alias;
        break;
      }
    }
    return (status: resolved, label: label);
  }
}
