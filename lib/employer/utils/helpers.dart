import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../localization/translation_keys.dart';

class Helpers {
  Helpers._();

  /// API values stay `educated` / `uneducated` / `both`.
  /// App UI: Professional job / General job (Hindi: शिक्षित / सामान्य नौकरी).
  static String targetUserTypeLabel(String? apiValue) {
    final raw = (apiValue ?? '').toLowerCase().trim();
    final normalized = raw
        .replaceAll('&', 'and')
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    switch (normalized) {
      case 'educated':
      case 'professional':
      case 'professional_job':
        return TKeys.audienceProfessional.tr;
      case 'uneducated':
      case 'nonprofessional':
      case 'non_professional':
      case 'general':
      case 'general_job':
        return TKeys.audienceNonprofessional.tr;
      case 'both':
      case 'all':
      case 'professional_and_nonprofessional':
      case 'professional_and_non_professional':
      case 'educated_and_uneducated':
      case 'professional_job_and_general_job':
        return TKeys.audienceBoth.tr;
      default:
        if (raw.contains('both') ||
            (raw.contains('professional') && raw.contains('non'))) {
          return TKeys.audienceBoth.tr;
        }
        return apiValue ?? '';
    }
  }

  /// Leading icon for target audience option.
  /// Graduation cap = Professional job, tools = General job.
  static IconData targetUserTypeIcon(String? apiValue) {
    switch ((apiValue ?? '').toLowerCase().trim()) {
      case 'educated':
      case 'professional':
        return Icons.school_rounded; // graduation cap
      case 'uneducated':
      case 'nonprofessional':
      case 'non_professional':
      case 'general':
        return Icons.handyman_rounded; // tools / general work
      case 'both':
        return Icons.groups_rounded;
      default:
        return Icons.work_outline_rounded;
    }
  }

  /// Mask mobile: +91 9512345780 → +91 *******780
  static String maskMobile(String mobile) {
    final cleaned = mobile.replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.length < 4) return cleaned;
    final visible = cleaned.substring(cleaned.length - 3);
    final masked = '*' * (cleaned.length - 3);
    return '$masked$visible';
  }

  /// API bools may arrive as bool / 1 / 0 / "true" / "false".
  static bool asBool(dynamic value) {
    if (value == true || value == 1) return true;
    if (value == false || value == 0 || value == null) return false;
    final s = value.toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }

  static String formatDate(DateTime? date, [String pattern = 'dd MMM yyyy']) {
    if (date == null) return '';
    return DateFormat(pattern).format(date);
  }

  static String formatDateString(String? dateStr, [String pattern = 'dd/MM/yy']) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    try {
      return DateFormat(pattern).format(DateTime.parse(dateStr).toLocal());
    } catch (_) {
      return dateStr;
    }
  }

  /// Usable date-time: `23/07/26 01:50 PM`
  static String formatDateTimeString(
    String? dateStr, [
    String pattern = 'dd/MM/yy hh:mm a',
  ]) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    try {
      return DateFormat(pattern).format(DateTime.parse(dateStr).toLocal());
    } catch (_) {
      return dateStr;
    }
  }

  /// Format API date/datetime values for UI (ISO → readable).
  static String formatDisplayDateValue(String raw, {bool withTime = false}) {
    final text = raw.trim();
    if (text.isEmpty) return text;
    try {
      final dt = DateTime.parse(text).toLocal();
      final hasTime = withTime ||
          text.contains('T') ||
          RegExp(r'\d{1,2}:\d{2}').hasMatch(text);
      if (hasTime) {
        return DateFormat('dd/MM/yy hh:mm a').format(dt);
      }
      return DateFormat('dd/MM/yy').format(dt);
    } catch (_) {
      return text;
    }
  }

  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inSeconds < 60) return TKeys.justNow.tr;
    if (diff.inMinutes < 60) {
      return TKeys.timeMinutesAgo.trParams({'count': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24) {
      return TKeys.timeHoursAgo.trParams({'count': '${diff.inHours}'});
    }
    if (diff.inDays < 7) {
      return TKeys.timeDaysAgo.trParams({'count': '${diff.inDays}'});
    }
    if (diff.inDays < 30) {
      return TKeys.timeWeeksAgo.trParams({
        'count': '${(diff.inDays / 7).floor()}',
      });
    }
    if (diff.inDays < 365) {
      return TKeys.timeMonthsAgo.trParams({
        'count': '${(diff.inDays / 30).floor()}',
      });
    }
    return TKeys.timeYearsAgo.trParams({
      'count': '${(diff.inDays / 365).floor()}',
    });
  }

  static String formatSalary(int? min, int? max) {
    if (min == null && max == null) return TKeys.notSpecified.tr;
    String fmt(int n) {
      if (n >= 100000) return '₹${(n / 100000).toStringAsFixed(1)}L';
      if (n >= 1000) return '₹${(n / 1000).toStringAsFixed(0)}K';
      return '₹$n';
    }

    if (min != null && max != null) {
      return TKeys.salaryRangeMonth.trParams({
        'min': fmt(min),
        'max': fmt(max),
      });
    }
    if (min != null) {
      return TKeys.salaryPlusMonth.trParams({'amount': fmt(min)});
    }
    return TKeys.upToSalaryMonth.trParams({'amount': fmt(max!)});
  }

  static String initialsFromName(String? name) {
    if (name == null || name.trim().isEmpty) return 'U';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  /// Prefer employer action / shortlist flags over listing status ("active").
  /// Used by My Jobs applicant cards, Home lists, and Available Candidates.
  static String resolveCandidateStatus(
    Map<String, dynamic> candidate, {
    String tab = '',
  }) {
    final action = candidate['employer_action'];
    if (action is Map) {
      final actionStatus =
          action['status']?.toString().toLowerCase().trim() ?? '';
      if (actionStatus.contains('hire')) return 'hired';
      if (actionStatus.contains('reject')) return 'rejected';
      if (actionStatus.contains('shortlist')) return 'shortlisted';
    }

    for (final flag in [
      candidate['is_shortlisted'],
      candidate['shortlisted'],
    ]) {
      if (flag == true || flag == 1 || flag?.toString() == '1') {
        return 'shortlisted';
      }
    }

    for (final key in [
      'employer_status',
      'hire_status',
      'application_status',
      'status_tab',
      'action_status',
      'status',
      'status_label',
    ]) {
      final raw = candidate[key]?.toString().toLowerCase().trim() ?? '';
      if (raw.isEmpty || raw == 'null') continue;
      if (raw.contains('hire')) return 'hired';
      if (raw.contains('reject')) return 'rejected';
      if (raw.contains('shortlist') ||
          raw == 'under_review' ||
          raw == 'review') {
        return 'shortlisted';
      }
    }

    final nested = candidate['actions'];
    if (nested is Map) {
      final nestedStatus =
          nested['status']?.toString().toLowerCase().trim() ?? '';
      if (nestedStatus.contains('hire')) return 'hired';
      if (nestedStatus.contains('reject')) return 'rejected';
      if (nestedStatus.contains('shortlist')) return 'shortlisted';
    }
    final pivot = candidate['pivot'];
    if (pivot is Map) {
      final pivotStatus =
          pivot['status']?.toString().toLowerCase().trim() ?? '';
      if (pivotStatus.contains('hire')) return 'hired';
      if (pivotStatus.contains('reject')) return 'rejected';
      if (pivotStatus.contains('shortlist')) return 'shortlisted';
    }

    final normalizedTab = tab.toLowerCase().trim();
    if (normalizedTab.isNotEmpty &&
        normalizedTab != 'applied' &&
        normalizedTab != 'pending' &&
        normalizedTab != 'all') {
      if (normalizedTab == 'under_review' || normalizedTab == 'review') {
        return 'shortlisted';
      }
      return normalizedTab;
    }
    return 'applied';
  }

  static Color statusColor(String status) {
    switch (status.toLowerCase().trim().replaceAll(' ', '_')) {
      case 'active':
        return const Color(0xFF16A34A); // green
      case 'inactive':
        return const Color(0xFFDC2626); // red
      case 'shortlisted':
      case 'shortlist':
        return const Color(0xFF7C3AED); // purple — same solid chip family
      case 'rejected':
      case 'not_available':
        return const Color(0xFFDC2626); // red
      case 'hired':
      case 'hire':
        return const Color(0xFF0F766E);
      case 'paused':
      case 'under_review':
        return const Color(0xFFD97706);
      case 'closed':
        return const Color(0xFF6B7280);
      case 'interview':
        return const Color(0xFF2563EB);
      default:
        return const Color(0xFF6B7280);
    }
  }

  static Color statusBgColor(String status) {
    switch (status.toLowerCase().trim().replaceAll(' ', '_')) {
      case 'active':
        return const Color(0xFFDCFCE7);
      case 'inactive':
      case 'rejected':
      case 'not_available':
        return const Color(0xFFFEE2E2);
      case 'shortlisted':
      case 'shortlist':
        return const Color(0xFFEDE9FE);
      case 'hired':
      case 'hire':
        return const Color(0xFFCCFBF1);
      case 'paused':
      case 'under_review':
        return const Color(0xFFFEF3C7);
      case 'closed':
        return const Color(0xFFF3F4F6);
      case 'interview':
        return const Color(0xFFDBEAFE);
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  static String statusLabel(String status) {
    final key = status.toLowerCase().trim().replaceAll(' ', '_').replaceAll('-', '_');
    switch (key) {
      case 'active':
        return TKeys.jobActive.tr;
      case 'inactive':
        return TKeys.jobInactive.tr;
      case 'paused':
        return TKeys.jobPaused.tr;
      case 'closed':
        return TKeys.jobClosed.tr;
      case 'draft':
        return TKeys.statusDraft.tr;
      case 'pending':
        return TKeys.statusPending.tr;
      case 'applied':
        return TKeys.applied.tr;
      case 'shortlisted':
      case 'shortlist':
        return TKeys.shortlisted.tr;
      case 'rejected':
        return TKeys.rejected.tr;
      case 'under_review':
      case 'review':
        return TKeys.underReview.tr;
      case 'interview':
        return TKeys.statusInterview.tr;
      case 'hired':
      case 'hire':
      case 'selected_hired':
        return TKeys.statusHired.tr;
      case 'published':
        return TKeys.statusPublished.tr;
      case 'selected':
        return TKeys.statusSelected.tr;
      default:
        if (key.contains('hire')) return TKeys.statusHired.tr;
        return fieldLabel(status);
    }
  }

  /// Localize API/snake_case field keys shown as labels.
  static String fieldLabel(String key) {
    switch (key.toLowerCase().trim()) {
      case 'date_of_birth':
      case 'dob':
        return TKeys.dateOfBirth.tr;
      case 'updated_at':
      case 'updated':
        return TKeys.updatedAt.tr;
      case 'created_at':
      case 'created':
        return TKeys.createdAt.tr;
      case 'experience_years':
      case 'experience':
        return TKeys.experienceYears.tr;
      case 'preference':
        return TKeys.preference.tr;
      case 'preferences':
        return TKeys.preferences.tr;
      case 'yes':
        return TKeys.yes.tr;
      case 'no':
        return TKeys.no.tr;
      default:
        return key
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .split(' ')
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
    }
  }

  /// Localize experience strings like "0 Years Experience" / numeric years.
  static String experienceLabel(dynamic yearsOrLabel, {dynamic years}) {
    int? count;
    if (years != null) {
      if (years is num) {
        count = years.toInt();
      } else {
        count = int.tryParse(years.toString().trim());
      }
    }
    if (count == null && yearsOrLabel is num) {
      count = yearsOrLabel.toInt();
    }
    final raw = yearsOrLabel?.toString().trim() ?? '';
    if (count == null && raw.isNotEmpty) {
      final match = RegExp(r'(\d+)').firstMatch(raw);
      if (match != null) count = int.tryParse(match.group(1)!);
    }
    return TKeys.yearsExperienceCount.trParams({
      'count': '${count ?? 0}',
    });
  }

  /// Localize preference entry text (e.g. "Experience: 0 years").
  static String preferenceValue(String raw) {
    final text = raw.trim();
    final pref = RegExp(
      r'experience\s*:\s*(\d+)\s*years?',
      caseSensitive: false,
    ).firstMatch(text);
    if (pref != null) {
      return TKeys.experiencePrefValue.trParams({'count': pref.group(1)!});
    }
    final years = RegExp(
      r'(\d+)\s*years?\s*experience',
      caseSensitive: false,
    ).firstMatch(text);
    if (years != null) {
      return TKeys.yearsExperienceCount.trParams({'count': years.group(1)!});
    }
    return text;
  }
}
