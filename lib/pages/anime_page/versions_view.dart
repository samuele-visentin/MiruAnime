import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// Lets the user choose which of the [versions] of an anime of an online list to open,
/// with their posters and whole titles.
class VersionsView extends StatelessWidget {
  static const _spacing = 14.0;

  final ListedAnime anime;
  final List<CatalogueAnime> versions;
  final ValueChanged<CatalogueAnime> onChosen;
  const VersionsView({
    super.key,
    required this.anime,
    required this.versions,
    required this.onChosen,
  });

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    final columns = formFactor.isPhone ? 1 : 2;
    return PageLayout(
      title: 'Quale versione?',
      subtitle: anime.title,
      showsBack: true,
      // Not a list view: the focus of a remote control doesn't reach what a list has
      // not built yet.
      builder: (context) => SingleChildScrollView(
        padding: context.pagePadding,
        child: Column(
          spacing: _spacing,
          children: [
            for (var start = 0; start < versions.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _spacing,
                  children: [
                    for (var i = start; i < start + columns; i++)
                      Expanded(
                        child: i < versions.length
                            ? _Version(
                                versions[i],
                                fallback: anime.thumbnail,
                                autofocus: i == 0 && formFactor.isTv,
                                onTap: () => onChosen(versions[i]),
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Version extends StatelessWidget {
  static const _radius = 16.0;
  static const _posterWidth = 92.0;

  final CatalogueAnime version;

  /// The poster to show if the site doesn't give one.
  final String fallback;
  final bool autofocus;
  final VoidCallback onTap;
  const _Version(
    this.version, {
    required this.fallback,
    required this.autofocus,
    required this.onTap,
  });

  String get _info => [
    ?version.year,
    if (version.episodes case final count?)
      count == 1 ? '1 episodio' : '$count episodi',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Pressable.outlined(
      onTap: onTap,
      autofocus: autofocus,
      radius: _radius,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          spacing: 14,
          children: [
            SizedBox(
              width: _posterWidth,
              height: _posterWidth * AnimeCard.posterRatio,
              child: CoverImage(
                url: version.image.isEmpty ? fallback : version.image,
                width: _posterWidth,
                height: _posterWidth * AnimeCard.posterRatio,
                radius: 10,
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  Text(version.title, style: texts.titleMedium),
                  Text(
                    version.isDubbed ? 'Doppiato in italiano' : 'Sottotitolato',
                    style: texts.labelMedium!.copyWith(color: colors.secondary),
                  ),
                  if (_info.isNotEmpty)
                    Text(
                      _info,
                      style: texts.bodySmall!.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
