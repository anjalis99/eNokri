import 'package:intl/intl.dart';

class JobRequestFormatUtils {
  static String formatSubmittedAt(String display, String raw) {
    final dateTime = _parseDateTime(raw) ?? _parseDateTime(display);
    if (dateTime != null) {
      final date = DateFormat('dd/MM/yyyy').format(dateTime);
      final time = DateFormat('hh:mm a').format(dateTime);
      return '$date · $time';
    }

    final fallback = display.isNotEmpty ? display : raw;
    if (fallback.isEmpty) return '';

    final dateOnly = formatDateOnly(fallback, '');
    final timeOnly = _extractTimeAmPm(fallback);
    if (dateOnly.isNotEmpty && timeOnly.isNotEmpty) {
      return '$dateOnly · $timeOnly';
    }
    return dateOnly.isNotEmpty ? dateOnly : fallback;
  }

  static String formatDateOnly(String display, String raw) {
    final dateTime = _parseDateTime(raw) ?? _parseDateTime(display);
    if (dateTime != null) {
      return DateFormat('dd/MM/yyyy').format(dateTime);
    }

    final value = display.isNotEmpty ? display : raw;
    if (value.isEmpty) return '';

    final ymd = value.split('T').first.split(' ').first.trim();
    final parts = ymd.split('-');
    if (parts.length == 3 && parts.every((p) => int.tryParse(p) != null)) {
      return '${parts[2].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[0]}';
    }

    return value;
  }

  static DateTime? _parseDateTime(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;

    try {
      return DateTime.parse(trimmed);
    } catch (_) {}

    for (final pattern in [
      'dd/MM/yyyy HH:mm',
      'dd/MM/yyyy hh:mm a',
      'dd-MM-yyyy HH:mm',
      'yyyy-MM-dd HH:mm:ss',
      'yyyy-MM-dd HH:mm',
    ]) {
      try {
        return DateFormat(pattern).parse(trimmed);
      } catch (_) {}
    }

    return null;
  }

  static String _extractTimeAmPm(String value) {
    final match = RegExp(
      r'(\d{1,2}:\d{2})(?::\d{2})?\s*(AM|PM|am|pm)?',
    ).firstMatch(value);
    if (match == null) return '';

    final timePart = match.group(1) ?? '';
    final meridiem = match.group(2);
    if (meridiem != null && meridiem.isNotEmpty) {
      return '$timePart ${meridiem.toUpperCase()}';
    }

    final parsed = _parseDateTime(value);
    if (parsed != null) {
      return DateFormat('hh:mm a').format(parsed);
    }
    return '';
  }
}
