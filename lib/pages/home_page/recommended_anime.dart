import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/section_title.dart';

/// The recommended anime, as wide banners with the plot if there is one.
class RecommendedAnime extends StatelessWidget {
  static const title = 'Raccomandati';

  final List<Anime> anime;
  final ValueChanged<Anime>? onFocus;

  /// Whether the first anime takes the focus when the page opens.
  final bool autofocus;
  const RecommendedAnime(
    this.anime, {
    super.key,
    this.onFocus,
    this.autofocus = false,
  });

  static const _maxRatio = 2.4;

  @override
  Widget build(BuildContext context) {
    if (anime.isEmpty) return const SizedBox.shrink();
    final formFactor = FormFactor.of(context);
    final height = formFactor == FormFactor.tablet ? 260.0 : 200.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(title, isDense: true),
        HorizontalStrip(
          key: const PageStorageKey(title),
          count: anime.length,
          itemWidth: min(
            MediaQuery.sizeOf(context).width - context.sidePadding.horizontal,
            height * _maxRatio,
          ),
          spacing: formFactor.isPhone ? 12 : 18,
          peek: 0.15,
          itemBuilder: (index, width) => _Banner(
            anime[index],
            width: width,
            height: height,
            autofocus: autofocus && index == 0,
            onFocus: onFocus == null ? null : () => onFocus!(anime[index]),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  static const _radius = 20.0;

  final Anime anime;
  final double width;
  final double height;
  final bool autofocus;
  final VoidCallback? onFocus;
  const _Banner(
    this.anime, {
    required this.width,
    required this.height,
    required this.autofocus,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    final background = context.colors.surface;
    final texts = context.texts;
    return Pressable.outlined(
      onTap: () => openAnime(context, anime),
      autofocus: autofocus,
      onFocus: onFocus,
      radius: _radius,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(
              url: anime.thumbnail,
              width: width,
              height: height,
              radius: _radius,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    background.withValues(alpha: 0),
                    background.withValues(alpha: 0.9),
                  ],
                  stops: const [0.25, 0.8],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    anime.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: texts.titleLarge,
                  ),
                  if (anime.description case final description?) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: texts.bodySmall!.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
