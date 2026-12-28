import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/gridview_anime.dart';
import 'package:miru_anime/widgets/paged_list_view.dart';
import 'package:miru_anime/widgets/shimmer_gridview_anime.dart';
import 'package:miru_anime/widgets/underline_title_close_button.dart';

class GenericPage extends StatefulWidget {
  final String url;
  final String name;
  final String route;

  const GenericPage({
    super.key,
    required this.url,
    required this.name,
    required this.route,
  });

  @override
  State<GenericPage> createState() => _GenericPageState();
}

class _GenericPageState extends State<GenericPage> {
  final _controller = ScrollController();
  late final _anime = PagedList<Anime>((page) async {
    final data = await AnimeWorldScraper().getGenericPageInfo(
      '${widget.url}$page',
    );
    return (items: data.list, maxPage: data.maxPage);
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

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      route: widget.route,
      scrollController: _controller,
      child: PagedListView(
        list: _anime,
        controller: _controller,
        loading: const ShimmerGridAnime(),
        header: (page) => UnderlineTitleWithCloseButton(
          text: '${widget.name}  •  Page: $page',
        ),
        builder: (anime) =>
            GridViewAnime(animeList: anime, controller: _controller),
      ),
    );
  }
}
