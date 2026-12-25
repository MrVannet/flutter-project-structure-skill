import 'package:flutter/material.dart';

import '../utils/extensions/context_extension.dart';
import '../theme/app_font_size.dart';
import 'app_label.dart';

/// Pagination footer: "Loading", "Loading.", "Loading..", ...
class LoadingMoreWidget extends StatefulWidget {
  const LoadingMoreWidget({super.key});

  @override
  State<LoadingMoreWidget> createState() => _LoadingMoreWidgetState();
}

class _LoadingMoreWidgetState extends State<LoadingMoreWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<int> _dotsAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat();
    _dotsAnimation = StepTween(begin: 0, end: 4).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = context.tr('loading');
    return Container(
      padding: const EdgeInsets.only(top: 5, bottom: 8),
      alignment: Alignment.bottomCenter,
      child: AnimatedBuilder(
        animation: _dotsAnimation,
        builder: (context, _) => AppLabel(
          text: label + '.' * (_dotsAnimation.value % 4),
          fontSize: AppFontSizes.titleSmall,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
