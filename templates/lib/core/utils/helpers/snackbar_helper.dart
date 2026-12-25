import 'package:flutter/material.dart';

/// Single home of snackbars. `ContextExtension.showSnackBar` delegates here.
class SnackBarHelper {
  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
