import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_color.dart';

enum AppImageType { network, asset, svg }

/// Network, asset or SVG image. Asset paths come from `utils/assets_path/`.
class AppImage extends StatelessWidget {
  final String path;
  final AppImageType type;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AppImage({
    super.key,
    required this.path,
    required this.type,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  const AppImage.network(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  }) : type = AppImageType.network;

  const AppImage.asset(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorWidget,
  }) : type = AppImageType.asset,
       placeholder = null;

  const AppImage.svg(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.errorWidget,
  }) : type = AppImageType.svg,
       placeholder = null;

  Widget get _error =>
      errorWidget ?? const Icon(Icons.broken_image, color: AppColors.grey);

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case AppImageType.network:
        return CachedNetworkImage(
          imageUrl: path,
          width: width,
          height: height,
          fit: fit,
          placeholder: (_, _) =>
              placeholder ??
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorWidget: (_, _, _) => _error,
        );
      case AppImageType.asset:
        return Image.asset(
          path,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _error,
        );
      case AppImageType.svg:
        return SvgPicture.asset(
          path,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _error,
        );
    }
  }
}
