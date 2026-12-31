import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/sites/animeworld/list_filters.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/pages/filter_page/filter_page.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/paged_list_view.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// A list of anime that the site divides in pages.
class GenericPage extends StatefulWidget {
  final String url;
  final String name;

  const GenericPage({super.key, required this.url, required this.name});

  @override
  State<GenericPage> createState() => _GenericPageState();
}

class _GenericPageState extends State<GenericPage> {
  final _controller = ScrollController();
  late final _filters = ListFilters.of(widget.url);
  late final _anime = PagedList<Anime>((page) async {
    final data = await AnimeWorldScraper().getGenericPageInfo(
      '${_filters?.url ?? widget.url}$page',
    );
    return (
      items: [
        for (final anime in data.list)
          if (_filters?.accepts(anime) ?? true) anime,
      ],
      maxPage: data.maxPage,
    );
  });

  @override
  void initState() {
    super.initState();
    _anime.refresh();
  }

  @override
  void dispose() {
    _anime.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFiltersChanged() {
    setState(() {});
    _anime.reset();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.name,
    trailing: switch (_filters) {
      null => null,
      final filters => FiltersButton(filters, onChanged: _onFiltersChanged),
    },
    builder: (context) => PagedListView(
      list: _anime,
      controller: _controller,
      loading: const AnimeGridSkeleton(),
      builder: (anime) => AnimeGrid(anime: anime, controller: _controller),
    ),
  );
}
