import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// The poster of an anime, with its title centered below.
///
/// The episode, if any, comes before the title: in this way, in a row of cards,
/// both start at the same height however long the titles are.
class AnimeCard extends StatelessWidget {
  static const posterRatio = 1.42;
  static const _radius = 12.0;

  final Anime anime;
  final double width;

  /// The line above the title.
  final String? episode;

  /// The position in a ranking.
  final String? rank;
  final bool autofocus;
  final VoidCallback? onFocus;

  /// Opens the page of the anime if null.
  final VoidCallback? onTap;

  /// Over the bottom of the poster.
  final Widget? badge;

  const AnimeCard({
    super.key,
    required this.anime,
    required this.width,
    this.episode,
    this.rank,
    this.autofocus = false,
    this.onFocus,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final height = width * posterRatio;
    return Pressable(
      onTap: onTap ?? () => openAnime(context, anime),
      onLongPress: () => openPage(context, ViewImage(url: anime.thumbnail)),
      autofocus: autofocus,
      onFocus: onFocus,
      builder: (context, isFocused) => SizedBox(
        width: width,
        child: Column(
          children: [
            FocusRing(
              isVisible: isFocused,
              radius: _radius,
              child: Stack(
                children: [
                  CoverImage(
                    url: anime.thumbnail,
                    width: width,
                    height: height,
                    radius: _radius,
                  ),
                  if (rank case final rank?)
                    Positioned(left: 0, bottom: 0, child: _Rank(rank)),
                  if (badge case final badge?)
                    Positioned(left: 6, bottom: 6, child: badge),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (episode case final episode?) ...[
              Text(
                episode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelMedium!.copyWith(
                  color: context.colors.secondary,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              anime.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: context.texts.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> openAnime(BuildContext context, Anime anime) =>
    openPage(context, AnimePage(url: anime.link));

/// It looks cut out of the corner of the poster: its color is the one of the page.
class _Rank extends StatelessWidget {
  final String rank;
  const _Rank(this.rank);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minWidth: 32),
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(AnimeCard._radius),
        ),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          rank,
          style: context.texts.titleMedium!.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}
