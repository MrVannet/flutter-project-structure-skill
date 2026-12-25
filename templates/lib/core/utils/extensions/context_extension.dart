import 'package:flutter/material.dart';

import '../../../localization/language.dart';
import '../helpers/snackbar_helper.dart';

extension ContextExtension on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  void showSnackBar(String message) => SnackBarHelper.show(this, message);

  void hideKeyboard() => FocusScope.of(this).unfocus();

  /// Translation for [key] in this context's locale. Use it in widgets: the
  /// widget then rebuilds when the language changes.
  String tr(String key, {Map<String, String>? args}) => Language.tr(
    key,
    args: args,
    languageCode: Localizations.localeOf(this).languageCode,
  );
}
