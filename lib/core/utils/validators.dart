/// Reusable form field validators aligned with `monthlycards_node_backend` Zod schemas.
class Validators {
  const Validators._();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value, {bool isRequired = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isRequired ? 'Email is required' : null;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static const Map<int, ({int min, int max})> _countryPhoneLengths = {
    1: (min: 10, max: 10),
    44: (min: 10, max: 11),
    60: (min: 9, max: 10),
    61: (min: 9, max: 9),
    65: (min: 8, max: 8),
    86: (min: 11, max: 11),
    91: (min: 10, max: 10),
    92: (min: 10, max: 10),
    94: (min: 9, max: 9),
    880: (min: 10, max: 10),
    966: (min: 9, max: 9),
    971: (min: 9, max: 9),
    977: (min: 10, max: 10),
  };

  static String? phone(
    String? value, {
    bool isRequired = true,
    int? countryCode,
  }) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return isRequired ? 'Mobile number is required' : null;
    }
    final rule = countryCode != null ? _countryPhoneLengths[countryCode] : null;
    if (rule != null) {
      if (digits.length < rule.min || digits.length > rule.max) {
        return rule.min == rule.max
            ? 'Enter a ${rule.min}-digit mobile number'
            : 'Enter a ${rule.min}-${rule.max} digit mobile number';
      }
      return null;
    }
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid mobile number';
    }
    return null;
  }

  static String? identifier(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number or email is required';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String label = 'Value'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return '$label must be 0 or greater';
    }
    return null;
  }
}
