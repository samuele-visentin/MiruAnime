import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';

/// An image of the site, cropped to fill its space.
class CoverImage extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  final double radius;

  /// Called if the image can't be loaded.
  final VoidCallback? onError;

  const CoverImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.radius = 12,
    this.onError,
  });

  /// Big pictures are decoded at about the size they are shown, to save memory.
  int _cacheWidth(BuildContext context) {
    final longestSide = max(width, height);
    final size = longestSide.isFinite
        ? longestSide * 1.5
        : MediaQuery.sizeOf(context).width;
    return (size * MediaQuery.devicePixelRatioOf(context)).round();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        memCacheWidth: _cacheWidth(context),
        errorListener: (_) => onError?.call(),
        placeholder: (_, _) => ColoredBox(color: colors.surfaceContainerLow),
        errorWidget: (_, _, _) => ColoredBox(
          color: colors.surfaceContainer,
          child: Center(
            child: Icon(
              Icons.image_not_supported_outlined,
              color: colors.onSurfaceVariant,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
