import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';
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
        SectionTitle(title),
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
  /// Leaves space for the focus.
  static const _verticalPadding = 8.0;

  final List<Anime> anime;
  final String? Function(Anime anime)? episodeOf;
  final bool isRanked;
  final bool autofocus;
  final ValueChanged<Anime>? onFocus;

  const AnimeStrip({
    super.key,
    required this.anime,
    this.episodeOf,
    this.isRanked = false,
    this.autofocus = false,
    this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    final padding = context.sidePadding;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding.copyWith(
        top: _verticalPadding,
        bottom: _verticalPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: formFactor.isPhone ? 12 : 18,
        children: [
          for (final (index, item) in anime.indexed)
            AnimeCard(
              anime: item,
              width: formFactor.posterWidth,
              episode: episodeOf?.call(item),
              rank: isRanked ? item.rank ?? '${index + 1}' : null,
              autofocus: autofocus && index == 0,
              onFocus: onFocus == null ? null : () => onFocus!(item),
            ),
        ],
      ),
    );
  }
}
