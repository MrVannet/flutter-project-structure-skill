import 'package:flutter/material.dart';

import '../theme/app_color.dart';
import '../theme/app_font_size.dart';
import 'app_label.dart';

class LoadingWidget extends StatelessWidget {
  final String? message;
  final double size;
  final Color? color;

  const LoadingWidget({super.key, this.message, this.size = 50.0, this.color});

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.primary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              strokeWidth: 4.0,
              color: effectiveColor,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            AppLabel(
              text: message!,
              fontSize: AppFontSizes.body,
              fontWeight: FontWeight.w600,
              color: effectiveColor,
            ),
          ],
        ],
      ),
    );
  }
}
