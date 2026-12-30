import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_search.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/search_field.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// A search that starts from [text], for the user to correct it.
class SearchPage extends StatefulWidget {
  final String text;
  const SearchPage({super.key, required this.text});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _text = TextEditingController(text: widget.text);
  final _search = AnimeSearch(
    (title) => AnimeWorldScraper().getSearchList(title),
  );

  @override
  void initState() {
    super.initState();
    _search.submit(widget.text);
  }

  @override
  void dispose() {
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Cerca a mano',
    builder: (context) => Column(
      children: [
        Padding(
          padding: context.sidePadding.copyWith(top: 8, bottom: 8),
          child: SearchField(
            controller: _text,
            onChanged: _search.onChanged,
            onSubmitted: _search.submit,
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: _search,
            builder: (_, _) => _content(),
          ),
        ),
      ],
    ),
  );

  Widget _content() {
    if (_search.isLoading) return const AnimeGridSkeleton();
    if (_search.error case final error?) {
      return DefaultErrorPage(
        error: '$error',
        onRetry: () => _search.submit(_text.text),
      );
    }
    return AnimeGrid<Anime>(
      anime: _search.results ?? const [],
      emptyText: 'Nessun risultato. Prova con una parola sola.',
    );
  }
}
