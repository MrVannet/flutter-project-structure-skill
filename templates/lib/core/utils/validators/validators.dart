import 'validation_messages.dart';

/// Single home of field validation rules.
class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^\+?[0-9]{8,15}$');
  static final RegExp _phoneSeparators = RegExp(r'[\s\-().]');
  static const int minPasswordLength = 6;

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  /// Accepts `012345678`, `012 345 678`, `012-345-678` and `+855 12 345 678`.
  static bool isPhone(String value) => _phone.hasMatch(normalizePhone(value));

  /// The phone number without spaces, dashes, dots or brackets; send this
  /// form to the API.
  static String normalizePhone(String value) =>
      value.replaceAll(_phoneSeparators, '');

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return ValidationMessages.required;
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return ValidationMessages.required;
    }
    if (!isEmail(value)) return ValidationMessages.emailInvalid;
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return ValidationMessages.required;
    if (value.length < minPasswordLength) {
      return ValidationMessages.passwordShort(minPasswordLength);
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return ValidationMessages.required;
    }
    if (!isPhone(value)) return ValidationMessages.phoneInvalid;
    return null;
  }

  static String? minLength(String? value, int length) {
    if (value == null || value.length < length) {
      return ValidationMessages.minLength(length);
    }
    return null;
  }
}
