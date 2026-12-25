import '../../../localization/language.dart';

/// Validation messages, translated when they are read.
class ValidationMessages {
  static String get required => Language.tr('validation_required');
  static String get emailInvalid => Language.tr('validation_email_invalid');
  static String get phoneInvalid => Language.tr('validation_phone_invalid');
  static String get passwordMismatch =>
      Language.tr('validation_password_mismatch');

  static String passwordShort(int length) =>
      Language.tr('validation_password_short', args: {'n': '$length'});

  static String minLength(int length) =>
      Language.tr('validation_min_length', args: {'n': '$length'});
}
