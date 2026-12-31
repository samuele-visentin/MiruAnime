import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/upcoming_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/list_filters.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/filter_page/filter_page.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/future_content.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';
import 'package:miru_anime/widgets/skeleton.dart';

enum _Type {
  tv('Anime'),
  ova('OVA'),
  ona('ONA'),
  special('Special'),
  movie('Movie');

  final String label;
  const _Type(this.label);

  List<Anime> of(UpComingAnime anime) => switch (this) {
    tv => anime.tv,
    ova => anime.ova,
    ona => anime.ona,
    special => anime.special,
    movie => anime.movie,
  };
}

/// The anime announced for a season.
class SpecificUpcomingPage extends StatefulWidget {
  final String name;
  final String url;
  const SpecificUpcomingPage({
    super.key,
    required this.name,
    required this.url,
  });

  @override
  State<SpecificUpcomingPage> createState() => _SpecificUpcomingPageState();
}

class _SpecificUpcomingPageState extends State<SpecificUpcomingPage> {
  var _type = _Type.tv;
  late final _filters = ListFilters.of(widget.url);

  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.name,
    trailing: switch (_filters) {
      null => null,
      final filters => FiltersButton(filters, onChanged: () => setState(() {})),
    },
    builder: (context) => Column(
      children: [
        Padding(
          padding: context.sidePadding.copyWith(top: 8),
          child: SegmentedTabs(
            options: _Type.values,
            labelOf: (type) => type.label,
            selected: _type,
            onSelected: (type) => setState(() => _type = type),
          ),
        ),
        Expanded(
          child: FutureContent(
            // Loaded again when the filters change.
            key: ValueKey(_filters?.query),
            load: () => AnimeWorldScraper().getUpcomingAnime(
              widget.url,
              filteredUrl: _filters?.url,
            ),
            loading: const AnimeGridSkeleton(),
            builder: (anime) =>
                AnimeGrid(key: PageStorageKey(_type), anime: _type.of(anime)),
          ),
        ),
      ],
    ),
  );
}
