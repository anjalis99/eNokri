import 'package:flutter/services.dart';

/// Normalizes Indian mobile input while preserving valid 10-digit numbers like 9180000000.
class MobileInputUtils {
  MobileInputUtils._();

  static String _digitsOnly(String? value) =>
      (value ?? '').replaceAll(RegExp(r'\D'), '');

  static bool _isValidLocalMobile(String digits) {
    return digits.length == 10 && RegExp(r'^[6-9]\d{9}$').hasMatch(digits);
  }

  /// Prefer 10 digits immediately after a redundant 91 country-code prefix.
  static String? _pickAfterCountryCode(String digits) {
    if (!digits.startsWith('91') || digits.length != 12) return null;
    final local = digits.substring(2);
    return _isValidLocalMobile(local) ? local : null;
  }

  /// Auth fields with +91 prefix: allow 10 digits, finalize pasted numbers.
  static String normalizeAuthMobileInput(String? value) {
    final digits = _digitsOnly(value);
    if (digits.isEmpty) return '';

    return digits.length > 10 ? digits.substring(0, 10) : digits;
  }

  static String normalizeIndianMobile(String? value) =>
      normalizeAuthMobileInput(value);

  static String finalizeIndianMobile(String? value) {
    var digits = _digitsOnly(value);
    if (digits.isEmpty) return '';

    if (digits.startsWith('0') && digits.length > 10) {
      digits = digits.substring(1);
    }

    if (digits.length == 10 && _isValidLocalMobile(digits)) {
      return digits;
    }

    if (digits.startsWith('91') && digits.length == 12) {
      final resolved = _pickAfterCountryCode(digits);
      if (resolved != null) return resolved;
    }

    return '';
  }

  static bool isValidIndianMobile(String value) {
    final digits = finalizeIndianMobile(value);
    return _isValidLocalMobile(digits);
  }
}

/// Login / register: +91 is shown separately — field holds up to 10 local digits.
class AuthMobileInputFormatter extends TextInputFormatter {
  const AuthMobileInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = FilteringTextInputFormatter.digitsOnly
        .formatEditUpdate(oldValue, newValue);
    return LengthLimitingTextInputFormatter(10)
        .formatEditUpdate(oldValue, digits);
  }
}

/// Generic mobile formatter for profile forms without a fixed +91 prefix.
class IndianMobileInputFormatter extends TextInputFormatter {
  const IndianMobileInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = FilteringTextInputFormatter.digitsOnly
        .formatEditUpdate(oldValue, newValue);
    return LengthLimitingTextInputFormatter(10)
        .formatEditUpdate(oldValue, digits);
  }
}
