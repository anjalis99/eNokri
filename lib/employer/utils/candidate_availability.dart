import 'package:get/get.dart';

import '../localization/translation_keys.dart';

/// Reads the seeker availability flags the API puts on candidate payloads.
/// While a seeker is not available, mobile and resume must never be shown.
class CandidateAvailability {
  CandidateAvailability._();

  static const nestedKeys = ['user', 'candidate', 'profile', 'item'];

  static const availabilityKeys = [
    'is_available',
    'availability_status',
    'availability_label',
    'availability_tag',
    'contact_hidden',
    'availability_updated_at',
  ];

  static const contactKeys = [
    'mobile',
    'mobile_display',
    'phone',
    'contact_phone',
    'contact_number',
    'resume',
    'resume_url',
    'resume_path',
    'cv_url',
  ];

  static bool isContactHidden(Map? data) {
    if (data == null) return false;
    if (_hiddenAt(data)) return true;
    for (final key in nestedKeys) {
      final nested = data[key];
      if (nested is Map && _hiddenAt(nested)) return true;
    }
    return false;
  }

  /// Badge text while hidden (`availability_tag` or the translated fallback).
  static String? tag(Map? data) {
    if (!isContactHidden(data)) return null;
    final tag = _readTag(data!) ??
        nestedKeys
            .map((k) => data[k])
            .whereType<Map>()
            .map(_readTag)
            .firstWhere((t) => t != null, orElse: () => null);
    return tag ?? TKeys.notAvailable.tr;
  }

  /// Returns a copy without mobile/resume keys when the seeker is not available.
  static Map<String, dynamic> stripContact(Map data) {
    final out = Map<String, dynamic>.from(data);
    if (!isContactHidden(out)) return out;
    for (final key in contactKeys) {
      out.remove(key);
    }
    for (final key in nestedKeys) {
      final nested = out[key];
      if (nested is Map) {
        final copy = Map<String, dynamic>.from(nested);
        for (final c in contactKeys) {
          copy.remove(c);
        }
        out[key] = copy;
      }
    }
    out['contact_hidden'] = true;
    return out;
  }

  static bool _hiddenAt(Map data) {
    if (_isTrue(data['contact_hidden'])) return true;
    if (data.containsKey('is_available') && _isFalse(data['is_available'])) {
      return true;
    }
    final status = data['availability_status']?.toString().toLowerCase();
    return status == 'not_available';
  }

  static String? _readTag(Map data) {
    final tag = data['availability_tag']?.toString().trim();
    return tag == null || tag.isEmpty ? null : tag;
  }

  static bool _isTrue(dynamic v) {
    if (v is bool) return v;
    final t = v?.toString().trim().toLowerCase();
    return t == 'true' || t == '1';
  }

  static bool _isFalse(dynamic v) {
    if (v is bool) return !v;
    final t = v?.toString().trim().toLowerCase();
    return t == 'false' || t == '0';
  }
}
