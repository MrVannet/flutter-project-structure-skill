import 'package:flutter/material.dart';

import '../theme/app_font_size.dart';

class AppLabel extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color? color;
  final FontWeight fontWeight;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? letterSpacing;
  final double? lineHeight;
  final TextDecoration? textDecoration;
  final FontStyle? fontStyle;
  final String? fontFamily;
  final VoidCallback? onTap;

  const AppLabel({
    super.key,
    required this.text,
    this.fontSize = AppFontSizes.small,
    this.color,
    this.fontWeight = FontWeight.normal,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.letterSpacing,
    this.lineHeight,
    this.textDecoration,
    this.fontStyle,
    this.fontFamily,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      style: TextStyle(
        fontSize: fontSize,
        // Null inherits the theme's text color (light and dark mode).
        color: color,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: lineHeight,
        decoration: textDecoration,
        fontStyle: fontStyle,
        fontFamily: fontFamily,
      ),
    );
    if (onTap == null) return textWidget;
    return GestureDetector(onTap: onTap, child: textWidget);
  }
}
