/// Shared field validation for create-profile (register) and personal-info update.
class PersonalInfoValidators {
  PersonalInfoValidators._();

  static const int fullNameMinLength = 3;

  /// Returns translation keys for invalid fields (empty map = valid).
  /// Keys: full_name, dob, address, city, locality
  static Map<String, String> validate({
    required String fullName,
    required bool hasDob,
    required String address,
    required bool hasCity,
    required bool hasLocality,
  }) {
    final errors = <String, String>{};

    final name = fullName.trim();
    if (name.isEmpty) {
      errors['full_name'] = 'full_name_required';
    } else if (name.length < fullNameMinLength) {
      errors['full_name'] = 'full_name_min';
    }

    if (!hasDob) {
      errors['dob'] = 'please_select_dob';
    }

    if (address.trim().isEmpty) {
      errors['address'] = 'address_required';
    }

    if (!hasCity) {
      errors['city'] = 'please_select_city';
    }

    if (!hasLocality) {
      errors['locality'] = 'please_select_locality';
    }

    return errors;
  }

  /// True when DOB is present via picker date or formatted text.
  static bool hasDob({DateTime? selectedDob, required String dobText}) {
    if (selectedDob != null) return true;
    return dobText.trim().isNotEmpty;
  }
}
