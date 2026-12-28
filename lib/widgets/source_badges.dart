import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';

/// Shows in which lists an anime is.
class SourceBadges extends StatelessWidget {
  static const _size = 24.0;

  final Set<AnimeSource> sources;
  const SourceBadges(this.sources, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'In: ${sources.map((source) => source.label).join(', ')}',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final source in AnimeSource.values)
          if (sources.contains(source))
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: switch (source) {
                AnimeSource.local => Container(
                  width: _size,
                  height: _size,
                  color: context.colors.surface,
                  child: Icon(
                    Icons.bookmark_rounded,
                    size: 16,
                    color: context.colors.secondary,
                  ),
                ),
                AnimeSource.anilist => _logo('AniList_logo'),
                AnimeSource.myAnimeList => _logo('MyAnimeList_Logo'),
              },
            ),
      ],
    ),
  );

  static Widget _logo(String name) => Image.asset(
    'assets/images/$name.png',
    width: _size,
    height: _size,
    excludeFromSemantics: true,
  );
}
