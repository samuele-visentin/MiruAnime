import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';
import 'package:miru_anime/widgets/section_title.dart';

/// A titled row of anime, hidden if there are none.
class AnimeRow extends StatelessWidget {
  final String title;
  final List<Anime> anime;

  /// The line above the title of every anime.
  final String? Function(Anime anime)? episodeOf;
  final bool isRanked;

  /// Whether the first anime takes the focus when the page opens.
  final bool autofocus;
  final ValueChanged<Anime>? onFocus;

  const AnimeRow({
    super.key,
    required this.title,
    required this.anime,
    this.episodeOf,
    this.isRanked = false,
    this.autofocus = false,
    this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    if (anime.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title, isDense: true),
        AnimeStrip(
          key: PageStorageKey(title),
          anime: anime,
          episodeOf: episodeOf,
          isRanked: isRanked,
          autofocus: autofocus,
          onFocus: onFocus,
        ),
      ],
    );
  }
}

/// A row of anime that scrolls horizontally, as high as its longest title.
class AnimeStrip extends StatelessWidget {
  final List<Anime> anime;
  final String? Function(Anime anime)? episodeOf;
  final bool isRanked;

  /// The position of the first anime, if [isRanked].
  final int firstRank;
  final bool autofocus;
  final ValueChanged<Anime>? onFocus;

  const AnimeStrip({
    super.key,
    required this.anime,
    this.episodeOf,
    this.isRanked = false,
    this.firstRank = 1,
    this.autofocus = false,
    this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    return HorizontalStrip(
      count: anime.length,
      itemWidth: formFactor.posterWidth,
      spacing: formFactor.isPhone ? 12 : 18,
      // The titles are already far enough from what follows.
      bottomPadding: 0,
      itemBuilder: (index, width) {
        final item = anime[index];
        return AnimeCard(
          anime: item,
          width: width,
          episode: episodeOf?.call(item),
          rank: isRanked ? item.rank ?? '${index + firstRank}' : null,
          autofocus: autofocus && index == 0,
          onFocus: onFocus == null ? null : () => onFocus!(item),
        );
      },
    );
  }
}
