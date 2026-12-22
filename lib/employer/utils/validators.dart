import '../../app/utils/mobile_input_utils.dart';
import '../constants/app_constants.dart';

class Validators {
  Validators._();

  static String? mobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number is required';
    }
    final digits = normalizeIndianMobile(value);
    if (digits == null || digits.length != AppConstants.phoneLength) {
      return 'Enter a valid 10-digit mobile number';
    }
    // Backend rule: Indian mobile must start with 6–9.
    if (!RegExp(r'^[6-9]').hasMatch(digits)) {
      return 'Mobile number must start with 6, 7, 8 or 9';
    }
    return null;
  }

  /// Strips +91 / 91 / spaces → pure 10-digit mobile, or null if invalid length.
  static String? normalizeIndianMobile(String? value) {
    if (value == null) return null;
    final digits = MobileInputUtils.finalizeIndianMobile(value);
    return digits.isEmpty ? null : digits;
  }

  static String? otp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'OTP is required';
    }
    if (value.length != AppConstants.otpLength) {
      return 'Enter ${AppConstants.otpLength}-digit OTP';
    }
    return null;
  }

  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? fullName(String? value) {
    final req = required(value, 'Full name');
    if (req != null) return req;
    final trimmed = value!.trim();
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters';
    }
    if (!RegExp(r'[a-zA-Z]').hasMatch(trimmed)) {
      return 'Enter a valid full name';
    }
    return null;
  }

  static String? address(String? value) {
    final req = required(value, 'Address');
    if (req != null) return req;
    final trimmed = value!.trim();
    if (trimmed.length < 5) {
      return 'Address must be at least 5 characters';
    }
    if (trimmed.length > 250) {
      return 'Address must be at most 250 characters';
    }
    return null;
  }

  static String? emailRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email ID is required';
    }
    return email(value);
  }

  static String? url(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final regex = RegExp(
        r"""^(https?:\/\/)?([\w\-]+(\.[\w\-]+)+)([\w\-\._~:/?#\[\]@!$&'()*+,;=]*)$""");
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid URL';
    }
    return null;
  }

  static String? gst(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final regex = RegExp(
        r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$');
    if (!regex.hasMatch(value.trim().toUpperCase())) {
      return 'Enter a valid GST number';
    }
    return null;
  }

  static String? minLength(String? value, int min, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    if (value.trim().length < min) {
      return '${fieldName ?? 'This field'} must be at least $min characters';
    }
    return null;
  }

  static String? salaryMin(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final n = int.tryParse(value.trim());
    if (n == null || n < 0) return 'Enter a valid salary';
    return null;
  }

  static String? openings(String? value) {
    if (value == null || value.trim().isEmpty) return 'Number of openings is required';
    final n = int.tryParse(value.trim());
    if (n == null || n < 1) return 'Minimum 1 opening required';
    return null;
  }

  static String? contactNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Contact number is required';
    }
    return mobile(value);
  }

  static String? companyName(String? value) {
    final req = required(value, 'Company name');
    if (req != null) return req;
    final trimmed = value!.trim();
    if (trimmed.length < 2) {
      return 'Company name must be at least 2 characters';
    }
    if (trimmed.length > 100) {
      return 'Company name must be at most 100 characters';
    }
    if (!RegExp(r'[a-zA-Z]').hasMatch(trimmed)) {
      return 'Enter a valid company name';
    }
    return null;
  }

  static String? businessType(String? value) {
    final req = required(value, 'Business type');
    if (req != null) return req;
    if (value!.trim().length < 2) {
      return 'Business type must be at least 2 characters';
    }
    return null;
  }

  static String? industryCategory(String? value) {
    return required(value, 'Industry category');
  }

  static String? industryCategoryId(int? value) {
    if (value == null) return 'Please select industry type';
    return null;
  }

  static String? companyAddress(String? value) {
    final req = required(value, 'Company address');
    if (req != null) return req;
    final trimmed = value!.trim();
    if (trimmed.length < 10) {
      return 'Company address must be at least 10 characters';
    }
    if (trimmed.length > 250) {
      return 'Company address must be at most 250 characters';
    }
    return null;
  }

  static String? companySize(String? value) {
    final req = required(value, 'Company size');
    if (req != null) return req;
    final trimmed = value!.trim();
    if (trimmed.length < 2) {
      return 'Enter a valid company size (e.g. 1-10, 11-50)';
    }
    if (trimmed.length > 50) {
      return 'Company size must be at most 50 characters';
    }
    return null;
  }

  static String? companyDescription(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final trimmed = value.trim();
    if (trimmed.length < 20) {
      return 'Description must be at least 20 characters';
    }
    if (trimmed.length > 500) {
      return 'Description must be at most 500 characters';
    }
    return null;
  }

  static String? hrName(String? value) {
    final req = required(value, 'HR name');
    if (req != null) return req;
    if (value!.trim().length < 2) {
      return 'HR name must be at least 2 characters';
    }
    return null;
  }

  static String? hrEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'HR email is required';
    }
    return email(value);
  }
}
