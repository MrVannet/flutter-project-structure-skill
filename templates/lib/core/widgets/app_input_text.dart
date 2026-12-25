import 'package:flutter/material.dart';

import '../theme/app_color.dart';
import '../utils/extensions/context_extension.dart';

class AppInputText extends StatelessWidget {
  final TextEditingController controller;
  final String? hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final bool isSearch;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? Function(String?)? validator;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;
  final bool enabled;
  final bool showBorder;

  /// For password managers, e.g. `[AutofillHints.username]`.
  final Iterable<String>? autofillHints;

  const AppInputText({
    super.key,
    required this.controller,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.isSearch = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.obscureText = false,
    this.validator,
    this.contentPadding,
    this.fillColor,
    this.enabled = true,
    this.showBorder = true,
    this.autofillHints,
  });

  InputBorder _border(Color color, [double width = 1]) => showBorder
      ? OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: color, width: width),
        )
      : InputBorder.none;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onChanged: onChanged,
      validator: validator,
      autofillHints: autofillHints,
      decoration: InputDecoration(
        filled: true,
        fillColor: fillColor ?? AppColors.white,
        hintText: hintText ?? (isSearch ? context.tr('search_hint') : null),
        prefixIcon:
            prefixIcon ??
            (isSearch ? const Icon(Icons.search, color: AppColors.grey) : null),
        suffixIcon: suffixIcon,
        contentPadding:
            contentPadding ??
            const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        enabledBorder: _border(AppColors.grey),
        disabledBorder: _border(AppColors.grey.withValues(alpha: 0.5)),
        focusedBorder: _border(AppColors.primary),
        errorBorder: _border(AppColors.error),
        focusedErrorBorder: _border(AppColors.error),
      ),
    );
  }
}
