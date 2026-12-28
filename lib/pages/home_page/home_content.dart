import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/home_page/recommended_anime.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_row.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/section_title.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';

/// The rows of anime of the home page, from the most to the least important.
List<(String title, List<Anime> anime)> homeSections(AnimeWorldHomePage page) =>
    [
      ('Ultimi episodi', page.all),
      ('In tendenza', page.trending),
      ('In corso', page.ongoing),
      ('Sub ITA', page.subITA),
      ('Doppiati ITA', page.dubbed),
      ('Nuove aggiunte', page.newAdded),
      (page.upcomingTitle, page.upcoming),
    ];

/// The home page on phones and tablets.
class HomeContent extends StatelessWidget {
  final AnimeWorldHomePage page;

  /// The anime that the user is watching.
  final List<Anime> ongoing;
  const HomeContent({super.key, required this.page, required this.ongoing});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey('home'),
      padding: EdgeInsets.only(bottom: context.pagePadding.bottom),
      children: [
        RecommendedAnime(anime: page.sliders),
        if (ongoing.isNotEmpty) _ContinueWatching(ongoing),
        if (page.topAnime.isNotEmpty) _TopAnime(page.topAnime),
        for (final (title, anime) in homeSections(page))
          AnimeRow(title: title, anime: anime),
      ],
    );
  }
}

class _ContinueWatching extends StatelessWidget {
  final List<Anime> anime;
  const _ContinueWatching(this.anime);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SectionTitle('Continua a guardare'),
        SingleChildScrollView(
          key: const PageStorageKey('ongoing'),
          scrollDirection: Axis.horizontal,
          padding: context.sidePadding.copyWith(top: 8, bottom: 8),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final item in anime) _OngoingCard(item)],
            ),
          ),
        ),
      ],
    );
  }
}

class _OngoingCard extends StatelessWidget {
  static const _radius = 16.0;

  final Anime anime;
  const _OngoingCard(this.anime);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Pressable.outlined(
      onTap: () => openAnime(context, anime),
      onLongPress: () => openPage(context, ViewImage(url: anime.thumbnail)),
      radius: _radius,
      child: Container(
        width: FormFactor.of(context).isPhone ? 236 : 280,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverImage(url: anime.thumbnail, width: 56, height: 76, radius: 10),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      episodeLabel(anime.info),
                      style: texts.labelMedium!.copyWith(
                        color: colors.secondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(anime.title, style: texts.titleSmall),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopAnime extends StatefulWidget {
  /// The rankings of the day, of the week and of the month.
  final List<List<Anime>> rankings;
  const _TopAnime(this.rankings);

  @override
  State<_TopAnime> createState() => _TopAnimeState();
}

class _TopAnimeState extends State<_TopAnime> {
  static const _labels = ['Oggi', 'Settimana', 'Mese'];

  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final isPhone = FormFactor.of(context).isPhone;
    final count = widget.rankings.length.clamp(1, _labels.length);
    final selected = _selected < count ? _selected : 0;
    final tabs = SegmentedTabs(
      options: [for (var i = 0; i < count; i++) i],
      labelOf: (index) => _labels[index],
      selected: selected,
      onSelected: (index) => setState(() => _selected = index),
      expanded: isPhone,
    );
    return Column(
      children: [
        SectionTitle('Top anime', trailing: isPhone ? null : tabs),
        if (isPhone)
          Padding(
            padding: context.sidePadding.copyWith(top: 4, bottom: 6),
            child: tabs,
          ),
        AnimeStrip(
          key: PageStorageKey('top$selected'),
          anime: widget.rankings[selected],
          isRanked: true,
        ),
      ],
    );
  }
}
