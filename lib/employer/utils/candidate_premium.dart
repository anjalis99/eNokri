import 'candidate_availability.dart';

/// Reads `is_premium` / `premium_badge` from candidate payloads (top level
/// or the nested `user` / `candidate` / `profile` / `item` blocks).
class CandidatePremium {
  CandidatePremium._();

  static const keys = ['is_premium', 'premium_badge'];

  /// True when the payload carries premium fields at all (even false/null).
  static bool hasInfo(Map? data) {
    if (data == null) return false;
    if (keys.any(data.containsKey)) return true;
    for (final key in CandidateAvailability.nestedKeys) {
      final nested = data[key];
      if (nested is Map && keys.any(nested.containsKey)) return true;
    }
    return false;
  }

  static bool isPremium(Map? data) {
    if (data == null) return false;
    if (badge(data) != null) return true;
    if (_isTrue(data['is_premium'])) return true;
    for (final key in CandidateAvailability.nestedKeys) {
      final nested = data[key];
      if (nested is Map && _isTrue(nested['is_premium'])) return true;
    }
    return false;
  }

  /// `premium_badge` text; null means no chip.
  static String? badge(Map? data) {
    if (data == null) return null;
    final own = _readBadge(data);
    if (own != null) return own;
    for (final key in CandidateAvailability.nestedKeys) {
      final nested = data[key];
      if (nested is Map) {
        final value = _readBadge(nested);
        if (value != null) return value;
      }
    }
    return null;
  }

  static String? _readBadge(Map data) {
    final value = data['premium_badge']?.toString().trim();
    if (value == null || value.isEmpty || value.toLowerCase() == 'null') {
      return null;
    }
    return value;
  }

  static bool _isTrue(dynamic v) {
    if (v is bool) return v;
    final t = v?.toString().trim().toLowerCase();
    return t == 'true' || t == '1';
  }
}
