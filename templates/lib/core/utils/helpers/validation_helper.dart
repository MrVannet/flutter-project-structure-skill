import '../validators/validators.dart';

/// Thin facade kept for compatibility; all rules live in [Validators].
class ValidationHelper {
  static String? email(String? value) => Validators.email(value);
  static String? password(String? value) => Validators.password(value);
  static String? phone(String? value) => Validators.phone(value);
}
