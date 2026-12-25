import 'validation_messages.dart';
import 'validators.dart';

/// Form-specific validators composed from [Validators].
class FormValidators {
  static String? loginUsername(String? value) => Validators.required(value);
  static String? loginEmail(String? value) => Validators.email(value);
  static String? loginPassword(String? value) => Validators.password(value);
  static String? registerPhone(String? value) => Validators.phone(value);

  static String? confirmPassword(String? value, String password) {
    final error = Validators.required(value);
    if (error != null) return error;
    if (value != password) return ValidationMessages.passwordMismatch;
    return null;
  }
}
