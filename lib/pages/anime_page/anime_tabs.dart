import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/comments.dart';
import 'package:miru_anime/pages/anime_page/details_section.dart';
import 'package:miru_anime/pages/anime_page/episode_list.dart';
import 'package:miru_anime/widgets/anime_row.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';

/// The parts of the page of an anime.
enum AnimeTab {
  episodes('Episodi'),
  details('Dettagli'),
  comments('Commenti'),
  related('Simili');

  final String label;
  const AnimeTab(this.label);
}

/// The parts of the page of an anime, one at a time.
class SliverAnimeTabs extends StatefulWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  final List<AnimeTab> tabs;
  final int episodeColumns;

  const SliverAnimeTabs({
    super.key,
    required this.details,
    required this.anime,
    this.tabs = AnimeTab.values,
    this.episodeColumns = 1,
  });

  @override
  State<SliverAnimeTabs> createState() => _SliverAnimeTabsState();
}

class _SliverAnimeTabsState extends State<SliverAnimeTabs> {
  late AnimeTab _selected = widget.tabs.first;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: context.sidePadding,
          child: SegmentedTabs(
            options: widget.tabs,
            labelOf: (tab) => tab.label,
            selected: _selected,
            onSelected: (tab) => setState(() => _selected = tab),
            autofocus: FormFactor.of(context).isTv,
          ),
        ),
      ),
      _content(),
    ],
  );

  Widget _content() {
    final AnimeWorldSpecificAnime(:correlati, :simili) = widget.anime;
    return switch (_selected) {
      AnimeTab.episodes => SliverEpisodes(
        widget.details,
        columns: widget.episodeColumns,
      ),
      AnimeTab.details => SliverToBoxAdapter(
        child: DetailsSection(details: widget.details, anime: widget.anime),
      ),
      AnimeTab.comments => SliverComments(load: widget.details.comments),
      AnimeTab.related => SliverToBoxAdapter(
        child: correlati.isEmpty && simili.isEmpty
            ? Padding(
                padding: context.pagePadding,
                child: const Text('Nessun anime'),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimeRow(title: 'Correlati', anime: correlati),
                  AnimeRow(title: 'Simili', anime: simili),
                ],
              ),
      ),
    };
  }
}
