import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/home_page/featured_anime.dart';
import 'package:miru_anime/pages/home_page/recommended_anime.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_row.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/fixed_image_view.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';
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
class HomeContent extends StatefulWidget {
  final AnimeWorldHomePage page;

  /// The anime that the user is watching.
  final List<Anime> ongoing;
  const HomeContent({super.key, required this.page, required this.ongoing});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  /// The rankings on the site, and how the first anime of each is introduced.
  static const _rankings = [
    ('Oggi', 'Primo nella top di oggi'),
    ('Settimana', 'Primo nella top della settimana'),
    ('Mese', 'Primo nella top del mese'),
  ];

  int _ranking = 0;

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final rankings = page.topAnime.take(_rankings.length).toList();
    final index = _ranking < rankings.length ? _ranking : 0;
    final top = rankings.elementAtOrNull(index) ?? const <Anime>[];
    final first = top.firstOrNull;
    final list = ListView(
      key: const PageStorageKey('home'),
      padding: EdgeInsets.only(bottom: context.pagePadding.bottom),
      children: [
        FeaturedAnime(first, label: _rankings[index].$2),
        if (widget.ongoing.isNotEmpty) _ContinueWatching(widget.ongoing),
        if (rankings.isNotEmpty)
          _TopAnime(
            labels: [
              for (final (label, _) in _rankings.take(rankings.length)) label,
            ],
            selected: index,
            onSelected: (index) => setState(() => _ranking = index),
            // The first one is at the top of the page.
            others: top.skip(1).toList(),
          ),
        RecommendedAnime(page.recommended),
        for (final (title, anime) in homeSections(page))
          AnimeRow(title: title, anime: anime),
      ],
    );
    if (first == null) return list;
    return FixedImageView(
      image: FeaturedImage(first),
      imageHeight: FeaturedAnime.heightOf(context),
      child: list,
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
        const SectionTitle('Continua a guardare', isDense: true),
        HorizontalStrip(
          key: const PageStorageKey('ongoing'),
          count: anime.length,
          itemWidth: FormFactor.of(context).isPhone ? 236 : 280,
          hasSameHeight: true,
          itemBuilder: (index, width) =>
              _OngoingCard(anime[index], width: width),
        ),
      ],
    );
  }
}

class _OngoingCard extends StatelessWidget {
  static const _radius = 16.0;

  final Anime anime;
  final double width;
  const _OngoingCard(this.anime, {required this.width});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Pressable.outlined(
      onTap: () => openAnime(context, anime),
      onLongPress: () => openPage(context, ViewImage(url: anime.thumbnail)),
      radius: _radius,
      child: Container(
        width: width,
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
                    Text(
                      anime.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: texts.titleSmall,
                    ),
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

/// A ranking, from the second position.
class _TopAnime extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final List<Anime> others;

  const _TopAnime({
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.others,
  });

  @override
  Widget build(BuildContext context) {
    final isPhone = FormFactor.of(context).isPhone;
    final tabs = SegmentedTabs(
      options: [for (var i = 0; i < labels.length; i++) i],
      labelOf: (index) => labels[index],
      selected: selected,
      onSelected: onSelected,
      expanded: isPhone,
    );
    return Column(
      children: [
        SectionTitle(
          'Top anime',
          isDense: true,
          trailing: isPhone ? null : tabs,
        ),
        if (isPhone)
          Padding(
            padding: context.sidePadding.copyWith(top: 4, bottom: 6),
            child: tabs,
          ),
        AnimeStrip(
          key: PageStorageKey('top$selected'),
          anime: others,
          isRanked: true,
          firstRank: 2,
        ),
      ],
    );
  }
}
