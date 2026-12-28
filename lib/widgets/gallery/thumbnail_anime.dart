import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/app_colors.dart';

class ThumbnailAnime extends StatelessWidget {
  final String image;
  final double height;
  final double width;
  const ThumbnailAnime({
    super.key,
    required this.image,
    this.height = 225,
    this.width = 155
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        fit: BoxFit.cover,
        imageUrl: image,
        memCacheWidth: _cacheWidth(context),
        width: width,
        height: height,
        fadeInCurve: Curves.fastOutSlowIn,
        placeholder: (_, _) => Container(
          decoration: const BoxDecoration(
            color: Color(0xff212121),
          ),
          width: width,
          height: height,
        ),
        errorWidget: (_, _, _) => const Icon(
          Icons.error,
          size: 22,
          color: AppColors.functionalred,
        ),
      ),
    );
  }
}
