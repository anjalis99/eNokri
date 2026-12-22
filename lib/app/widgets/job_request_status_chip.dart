import 'package:flutter/material.dart';

import 'job_status_badge.dart';

/// Back-compat wrapper — uses shared [JobStatusBadge] design.
class JobRequestStatusChip extends StatelessWidget {
  final String status;
  final String label;

  const JobRequestStatusChip({
    super.key,
    required this.status,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return JobStatusBadge(status: status, label: label);
  }
}
