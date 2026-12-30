import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';

/// The filters that can be added to one of the lists of the site.
///
/// The lists of the site can't be filtered, but almost all of them are also a
/// search with some filters already set: the user adds the others to those.
class ListFilters {
  /// The filters that make the list, or null if it isn't a search: then only
  /// the anime already loaded can be filtered, with [accepts].
  final String? _list;

  /// The filters that the user can change.
  final List<SearchFilter> all;

  /// What the list is sorted by when the user hasn't chosen.
  final FilterOption? _defaultOrder;

  ListFilters._(this._list, this.all, [this._defaultOrder]) {
    reset();
  }

  factory ListFilters._search(
    String list, {
    Set<String> hidden = const {},
    String order = '0',
  }) {
    final filters = AnimeWorldFilters();
    final set = [
      for (final parameter in list.split('&'))
        if (parameter.isNotEmpty) parameter.split('=').first,
    ];
    final genres = list
        .split('&')
        .where((parameter) => parameter.startsWith('genre='));
    final narrows = genres.length == 1;
    return ListFilters._(
      // The anime must have the genre of the list and also the chosen ones.
      narrows && !set.contains('genre_mode') ? '$list&genre_mode=and' : list,
      [
        for (final filter in filters.all)
          if (filter == filters.genres && narrows)
            SearchFilter(filter.label, [
              for (final option in filter.options)
                if (option.query.startsWith('&genre=') &&
                    option.query != '&${genres.single}')
                  option,
            ])
          else if (!set.contains(filter.name) && !hidden.contains(filter.name))
            filter,
      ],
      filters.order.options
          .where((option) => option.query == '&sort=$order')
          .firstOrNull,
    );
  }

  /// The filters for the list at [url], or null if it can't have any.
  static ListFilters? of(String url) {
    final uri = Uri.parse(url);
    return switch (uri.pathSegments) {
      ['updated'] => ListFilters._(null, [AnimeWorldFilters().subtitles]),
      // In another order they wouldn't be the newest.
      ['newest'] => ListFilters._search('&sort=1'),
      ['ongoing'] => ListFilters._search('&status=0', order: '1'),
      ['animes'] => ListFilters._search('&type=0'),
      ['ova'] => ListFilters._search('&type=1'),
      ['ona'] => ListFilters._search('&type=2'),
      ['specials'] => ListFilters._search('&type=3'),
      ['movies'] => ListFilters._search('&type=4'),
      ['music'] => ListFilters._search('&type=5'),
      ['genre', final slug] => switch (_genreIds[slug]) {
        null => null,
        final id => ListFilters._search('&genre=$id'),
      },
      ['upcoming', final year, final season] => ListFilters._search(
        '&year=$year&season=$season',
        // The page already divides them by type, in its own order.
        hidden: const {'type', 'status', 'sort'},
      ),
      ['filter'] => _ofSearch(uri),
      _ => null,
    };
  }

  static ListFilters _ofSearch(Uri uri) {
    final hasGenres = uri.queryParameters.containsKey('genre');
    final list = [
      for (final parameter in uri.query.split('&'))
        if (switch (parameter.split('=').first) {
          '' || 'page' || 'sort' => false,
          'genre_mode' => hasGenres,
          _ => true,
        })
          '&$parameter',
    ];
    return ListFilters._search(
      list.join(),
      order: uri.queryParameters['sort'] ?? '0',
    );
  }

  /// How many filters the user has changed.
  int get activeCount => all
      .where(
        (filter) => filter.selected.any((option) => option != _defaultOrder),
      )
      .length;

  /// The choices of the user, to know when they change.
  String get query => all
      .expand((filter) => filter.selected)
      .map((option) => option.query)
      .join();

  /// The address of the filtered list, ready for the page number to be
  /// appended, or null if the list has to be loaded as it is.
  String? get url => _list == null || activeCount == 0
      ? null
      : '${AnimeWorldEndPoints.advanceSearch}$_list$query&page=';

  /// Whether [anime] has to be shown, when the site can't filter the list.
  bool accepts(Anime anime) =>
      _list != null ||
      activeCount == 0 ||
      query.contains(anime.isDubbed ? '&dub=1' : '&dub=0');

  void reset() {
    for (final filter in all) {
      filter.select({
        if (filter.options.contains(_defaultOrder)) _defaultOrder!,
      });
    }
  }
}

/// The genres in the addresses of the site, with their number in the search.
const _genreIds = {
  'arti-marziali': 3,
  'avanguardia': 5,
  'adventure': 2,
  'action': 1,
  'bambini': 47,
  'commedia': 4,
  'demoni': 6,
  'drama': 7,
  'ecchi': 8,
  'fantasy': 9,
  'game': 10,
  'harem': 11,
  'hentai': 43,
  'horror': 13,
  'isekai': 49,
  'josei': 14,
  'magic': 16,
  'mecha': 18,
  'military': 19,
  'mistery': 21,
  'music': 20,
  'parody': 22,
  'police': 23,
  'psychological': 24,
  'romance': 46,
  'samurai': 26,
  'sci-fi': 28,
  'school': 27,
  'seinen': 29,
  'sentimental': 25,
  'shoujo': 30,
  'shoujo-ai': 31,
  'shounen': 32,
  'shounen-ai': 33,
  'supernatural': 37,
  'slice-of-life': 34,
  'space': 35,
  'sports': 36,
  'historical': 12,
  'super-power': 38,
  'thriller': 39,
  'vampire': 40,
  'veicoli': 48,
  'yaoi': 41,
  'yuri': 42,
};
