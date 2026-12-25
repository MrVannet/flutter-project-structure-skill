import 'package:flutter/material.dart';

extension WidgetExtension on Widget {
  Widget paddingAll(double value) =>
      Padding(padding: EdgeInsets.all(value), child: this);

  Widget paddingSymmetric({double horizontal = 0, double vertical = 0}) =>
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontal,
          vertical: vertical,
        ),
        child: this,
      );

  Widget paddingOnly({
    double left = 0,
    double right = 0,
    double top = 0,
    double bottom = 0,
  }) => Padding(
    padding: EdgeInsets.only(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
    ),
    child: this,
  );

  Widget center() => Center(child: this);

  Widget width(double value) => SizedBox(width: value, child: this);

  Widget height(double value) => SizedBox(height: value, child: this);

  Widget background(Color color) => ColoredBox(color: color, child: this);

  Widget onTap(VoidCallback onTap) =>
      GestureDetector(onTap: onTap, child: this);

  Widget card({
    double radius = 12,
    double elevation = 2,
    EdgeInsets padding = const EdgeInsets.all(12),
  }) => Card(
    elevation: elevation,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
    child: Padding(padding: padding, child: this),
  );

  Widget visible(bool isVisible) => isVisible ? this : const SizedBox.shrink();

  Widget expanded({int flex = 1}) => Expanded(flex: flex, child: this);

  Widget flexible({int flex = 1}) => Flexible(flex: flex, child: this);
}
