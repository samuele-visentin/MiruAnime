import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/logic/anime_search.dart';
import 'package:miru_anime/pages/drawer_page/drawer.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/gridview_anime.dart';
import 'package:miru_anime/widgets/shimmer_gridview_anime.dart';

class SearchPage extends StatefulWidget {
  static const route = '/search';
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// Shown again when the page is reopened.
  static List<Anime>? _lastResults;

  final _controller = ScrollController();
  final _search = AnimeSearch(
    (title) => AnimeWorldScraper().getSearchList(title),
    initialResults: _lastResults,
  );

  @override
  void initState() {
    super.initState();
    _search.addListener(() => _lastResults = _search.results);
  }

  @override
  void dispose() {
    _search.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawerMenu(
        route: SearchPage.route,
        scrollController: _controller,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          //mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Padding(padding: EdgeInsets.symmetric(vertical: 4.0)),
            _searchBar(),
            const Padding(padding: EdgeInsets.symmetric(vertical: 5.0)),
            Expanded(child: _results()),
          ],
        ),
      ),
    );
  }

  Widget _searchBar(){
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Builder(builder: (context) {
            return IconButton(
              iconSize: 22,
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: FaIcon(FontAwesomeIcons.bars, color: Theme.of(context).colorScheme.secondary,),
              splashRadius: 25,
            );
          }),
          SizedBox(
            width: MediaQuery.of(context).size.width * 0.85,
            height: 55,
            child: Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                height: 55,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    children: [
                      FaIcon(
                        FontAwesomeIcons.magnifyingGlass,
                        size: 19,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      //const Padding(padding: const EdgeInsets.symmetric(horizontal: 8.0)),
                      Expanded(
                        child: TextField(
                          textInputAction: TextInputAction.search,
                          autocorrect: false,
                          autofocus: true,
                          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                            color: Theme.of(context).colorScheme.onSurface
                          ),
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            hoverColor: Theme.of(context).colorScheme.onSurface,
                            border: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.only(left: 10,right: 10),
                            hintText: 'Cerca un titolo...',
                            hintStyle: const TextStyle(
                              fontSize: 16,
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w400,
                              color: AppColors.grey,
                              letterSpacing: 0.15
                            ),
                          ),
                          cursorColor: Theme.of(context).colorScheme.onSurface,
                          textCapitalization: TextCapitalization.sentences,
                          onSubmitted: _search.submit,
                          onChanged: _search.onChanged,
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: FaIcon(
                            FontAwesomeIcons.circleXmark,
                            size: 20,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
            ),
          ),
        ],
      ),
    );
  }

  Widget _results() {
    return ListenableBuilder(
      listenable: _search,
      builder: (_, _) {
        if (_search.isLoading) return const ShimmerGridAnime();
        if (_search.error case final error?) {
          return DefaultErrorPage(error: error.toString());
        }
        final results = _search.results;
        return results == null
            ? const SizedBox.shrink()
            : GridViewAnime(animeList: results, controller: _controller);
      },
    );
  }
}
