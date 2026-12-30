import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/backend/models/news.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/models/upcoming_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/anime_section.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';

// Functions that turn the pages of AnimeWorld into models.
//
// They don't use the network nor any state, so they can be tested with a string
// and run in another isolate. An element that is missing or has changed only
// removes the data it holds: an exception is thrown just when nothing useful is
// left in the page.

final _spaces = RegExp(r'\s+');
final _cssUrl = RegExp(r'''url\(\s*["']?([^"')]+)["']?\s*\)''');
AnimeWorldHomePage parseHomePage(String body) {
  final page = html.parse(body);
  final tabs = page.querySelectorAll('.hotnew > div.widget-body > div.content');
  final widgets = page.querySelectorAll('#main > div.content > div.widget');
  final filmLists = page.querySelectorAll('div.widget-body > div.film-list');

  final ongoing =
      _widgetByTitle(widgets, 'in corso') ?? widgets.elementAtOrNull(3);
  final upcoming =
      _widgetByTitle(widgets, 'uscite') ?? filmLists.elementAtOrNull(1);

  final home = AnimeWorldHomePage(
    topAnime: page
        .querySelectorAll('.ranking > div.widget-body > div.content')
        .map(_parseRanking)
        .where((ranking) => ranking.isNotEmpty)
        .toList(growable: false),
    sliders: _parseList(
      page.querySelectorAll(
        '#swiper-container > div.items.swiper-wrapper > div.item.swiper-slide',
      ),
    ),
    all: _parseTab(tabs, 'all'),
    subITA: _parseTab(tabs, 'sub'),
    dubbed: _parseTab(tabs, 'dub'),
    trending: _parseTab(tabs, 'trending'),
    ongoing: _parseList(
      ongoing?.querySelectorAll('div.owl-carousel > div.item'),
    ),
    newAdded: _parseList(
      page.querySelectorAll('.simple-film-list > div.widget-body > div.item'),
    ),
    upcoming: _parseList(upcoming?.querySelectorAll('.inner')),
    upcomingTitle: _upcomingTitle(upcoming),
  );
  if (home.isEmpty) {
    throw const AnimeWorldException(
      'Nessun anime trovato nella pagina principale del sito',
    );
  }
  return home;
}

List<Anime> parseSearch(String body) =>
    _parseList(html.parse(body).querySelectorAll('div.film-list > div.item'));

AnimeGenericData parseAnimeList(String body) {
  final page = html.parse(body);
  return AnimeGenericData(
    _uniqueByTitle(
      _parseList(page.querySelectorAll('.film-list > .item > .inner')),
    ),
    _parseMaxPage(page),
  );
}

NewsData parseNews(String body) {
  final page = html.parse(body);
  final news = page
      .querySelectorAll('div.post-list > div.item.row')
      .map(
        (element) => News(
          title: element.textOf('.title') ?? '',
          url: AnimeWorldEndPoints.resolve(element.attr('a', 'href') ?? ''),
          body: element.textOf('div.text') ?? '',
          views: element.textOf('div.views') ?? '',
          time: element.textOf('div.date') ?? '',
          img: element.image ?? '',
          type: element
              .querySelectorAll('span.badge.badge-primary')
              .map((badge) => badge.text)
              .join(', '),
        ),
      )
      .toList();
  return NewsData(news, _parseMaxPage(page));
}

List<Href> parseUpcomingSections(String body) => html
    .parse(body)
    .querySelectorAll('.horiznav_nav > ul > li > a')
    .map(_parseHref)
    .where((section) => section.name != '...')
    .toList();

UpComingAnime parseUpcomingAnime(String body) {
  final lists = html
      .parse(body)
      .querySelectorAll('.film-listnext')
      .map((list) => _parseList(list.querySelectorAll('.item > .inner')))
      .toList();
  List<Anime> list(int index) => lists.elementAtOrNull(index) ?? const [];
  return UpComingAnime(
    tv: list(0),
    ova: list(1),
    ona: list(2),
    special: list(3),
    movie: list(4),
  );
}

List<UserComment> parseComments(String body) => html
    .parse(body)
    .querySelectorAll('div.widget.comment-wrapper')
    .map(
      (comment) => UserComment(
        image: comment.attr('img.comment-author-image', 'src') ?? '',
        text: _commentText(comment, '.comment-content'),
        name: _commentText(comment, '.comment-author-name'),
        time: comment.textOf('.comment-date')?.split(' ').first ?? '',
      ),
    )
    .where((comment) => comment.text.isNotEmpty)
    .toList();

/// Parses the page of an anime, which was loaded from [url].
AnimeWorldSpecificAnime parseAnimePage(String body, Uri url) {
  final page = html.parse(body);
  final title = page.textOf('h2.title');
  if (title == null) {
    throw const AnimeWorldException('Scheda dell\'anime non trovata');
  }
  final info = _AnimeInfo(page);
  final episodes = info.text('episodi', 8);
  final status = info.link('stato', 9);
  final nextEpisode = page.querySelector('#next-episode')?.attributes;

  return AnimeWorldSpecificAnime(
    image: page.attr('#thumbnail-watch > img', 'src') ?? '',
    title: title,
    animeID: page.attr('#animeId', 'data-id') ?? _animeIdFromUrl(url),
    comment: AnimeWorldComment(
      referer: url.toString(),
      token: page.attr('meta#csrf-token', 'content') ?? '',
      commentId:
          page.attr('#player', 'data-anime-id') ??
          page.attr('#loveButton', 'data-id') ??
          '',
    ),
    description:
        page.textOf('div.desc')?.replaceAll(_spaces, ' ') ??
        'Nessuna descrizione disponibile',
    info: DetailAnime(
      categoria: info.text('categoria', 0),
      audio: info.link('audio', 1),
      releaseDate: info.text('data di uscita', 2),
      season: info.link('stagione', 3),
      studio: info.links('studio', 4),
      genre: info.links('genere', 5),
      voto: info.text('voto', 6),
      durata: info.text('durata', 7),
      numberEpisode: episodes,
      status: status,
      views: info.text('visualizzazioni', 10),
    ),
    servers: _parseServers(page, lastEpisode: episodes),
    simili: _parseList(page.querySelectorAll('div.film-list > div.item')),
    correlati: _parseList(page.querySelectorAll('div.related > div.item')),
    state: switch (status.name) {
      'Non rilasciato' => AnimeState.toBeRelease,
      'Finito' => AnimeState.finish,
      'In corso' => AnimeState.ongoing,
      _ => AnimeState.undefined,
    },
    nextEpisode: [
      nextEpisode?['data-calendar-date'],
      nextEpisode?['data-calendar-time'],
    ].nonNulls.join(' '),
    anilistLink: page.attr('#anilist-button', 'href'),
    myanimelistLink: page.attr('#mal-button', 'href'),
  );
}

/// The table with the details of an anime.
///
/// A detail is looked up by its label. Its position is used as a fallback, if the
/// table has the expected number of rows.
class _AnimeInfo {
  static const _rows = 11;

  final List<Element> _values;
  final Map<String, Element> _byLabel;

  factory _AnimeInfo(Document page) {
    final table = page.querySelector('div.widget.info div.info > div.row');
    final values = table?.querySelectorAll('dd') ?? const [];
    final byLabel = <String, Element>{};
    for (final value in values) {
      final label = value.previousElementSibling;
      if (label?.localName != 'dt') continue;
      byLabel[label!.text.replaceAll(':', '').trim().toLowerCase()] = value;
    }
    return _AnimeInfo._(values, byLabel);
  }

  _AnimeInfo._(this._values, this._byLabel);

  Element? _find(String label, int position) =>
      _byLabel[label] ?? (_values.length == _rows ? _values[position] : null);

  String text(String label, int position) =>
      _find(label, position)?.text.trim() ?? '';

  Href link(String label, int position) => Href(
    text(label, position),
    _find(label, position)?.attr('a', 'href') ?? '',
  );

  List<Href> links(String label, int position) =>
      _find(label, position)?.querySelectorAll('a').map(_parseHref).toList() ??
      [];
}

List<AnimeWorldServer> _parseServers(
  Document page, {
  required String lastEpisode,
}) {
  final servers = <AnimeWorldServer>[];
  for (final element in page.querySelectorAll('div.server')) {
    final name = ServerName.fromSiteId(element.attributes['data-name']);
    if (name == ServerName.none) continue;
    servers.add(
      AnimeWorldServer(
        name: name,
        canDownload: name != ServerName.youtube,
        listEpisode: [
          for (final episode in element.querySelectorAll('a'))
            if (episode.attributes['data-id'] case final id?)
              AnimeWorldEpisode(
                title: episode.text.trim(),
                commentID: episode.attributes['data-episode-id'] ?? '',
                dataID: id,
                isFinal: episode.text.trim() == lastEpisode,
                referer: AnimeWorldEndPoints.resolve(
                  episode.attributes['href'] ?? '',
                ),
              ),
        ],
      ),
    );
  }
  // The server of the site is the most reliable one, so it goes first.
  final own = servers.indexWhere((s) => s.name == ServerName.animeworld);
  if (own > 0) servers.insert(0, servers.removeAt(own));
  return servers;
}

/// `/play/title.ID/episode` -> `ID`
String _animeIdFromUrl(Uri url) =>
    url.toString().split('.').last.split('/').first;

const _tabNames = ['all', 'sub', 'dub', 'trending'];

/// Finds a tab by its name, or by its position if the site gives it a name that
/// isn't known.
List<Anime> _parseTab(List<Element> tabs, String name) {
  String? nameOf(Element tab) => tab.attributes['data-name'];

  var tab = tabs.where((tab) => nameOf(tab) == name).firstOrNull;
  if (tab == null) {
    final candidate = tabs.elementAtOrNull(_tabNames.indexOf(name));
    if (candidate != null && !_tabNames.contains(nameOf(candidate))) {
      tab = candidate;
    }
  }
  return _uniqueByTitle(_parseList(tab?.querySelectorAll('.item > .inner')));
}

/// A ranking has a bigger first anime, followed by the others.
List<Anime> _parseRanking(Element ranking) => _parseList([
  ...ranking.querySelectorAll('div.item-top').take(1),
  ...ranking.querySelectorAll('div.item'),
]);

List<Anime> _parseList(Iterable<Element>? elements) =>
    elements?.map(_parseAnime).nonNulls.toList() ?? [];

/// Returns null if [element] doesn't have what is needed to open the anime.
Anime? _parseAnime(Element element) {
  // An image can be inside another link of class "name", without any text.
  final name = element
      .querySelectorAll('a.name')
      .where((link) => link.text.trim().isNotEmpty)
      .firstOrNull;
  final href = name?.attributes['href'];
  if (name == null || href == null) return null;
  final title = name.text.trim();
  return Anime(
    title: title,
    link: AnimeWorldEndPoints.resolve(href),
    thumbnail: element.image ?? element.backgroundImage ?? '',
    rank: element.textOf('i.rank'),
    description: element.textOf('div.info > p'),
    isDubbed:
        title.contains('(ITA)') ||
        element.querySelector('.status > .dub') != null,
  );
}

Href _parseHref(Element link) =>
    Href(link.text.trim(), link.attributes['href'] ?? '');

List<Anime> _uniqueByTitle(List<Anime> list) {
  final titles = <String>{};
  return list.where((anime) => titles.add(anime.title)).toList();
}

int _parseMaxPage(Document page) =>
    int.tryParse(page.textOf('.total') ?? '') ?? 1;

Element? _widgetByTitle(List<Element> widgets, String title) => widgets
    .where(
      (widget) =>
          widget.textOf('div.widget-title')?.toLowerCase().contains(title) ??
          false,
    )
    .firstOrNull;

/// The title with the season of the anime, such as "Uscite Inverno 2027".
String _upcomingTitle(Element? upcoming) {
  const title = 'Prossime uscite';
  final season = _widgetTitle(upcoming)
      ?.replaceFirst(RegExp(r'^(prossime )?uscite', caseSensitive: false), '')
      .trim();
  return season == null || season.isEmpty ? title : '$title · $season';
}

/// The title of the widget that contains [element], or that is it.
String? _widgetTitle(Element? element) {
  for (var parent = element; parent != null; parent = parent.parent) {
    if (parent.classes.contains('widget')) {
      return parent.textOf('div.widget-title > div.title');
    }
  }
  return null;
}

/// The text of a part of a comment, where the emojis are images.
String _commentText(Element comment, String selector) {
  final element = comment.querySelector(selector);
  if (element == null) return '';
  for (final image in element.querySelectorAll('img')) {
    image.replaceWith(Text(image.attributes['alt'] ?? ''));
  }
  return element.text.replaceAll(_spaces, ' ').trim();
}

extension on Element {
  /// The address of the first image.
  String? get image => switch (attr('img', 'src')) {
    final src? when src.isNotEmpty => AnimeWorldEndPoints.resolve(src),
    _ => null,
  };

  String? get backgroundImage {
    final url = _cssUrl.firstMatch(attributes['style'] ?? '')?.group(1);
    return url == null ? null : AnimeWorldEndPoints.resolve(url.trim());
  }
}

extension on Node {
  Element? _query(String selector) => switch (this) {
    final Element element => element.querySelector(selector),
    final Document document => document.querySelector(selector),
    _ => null,
  };

  /// The text of the first match of [selector], or null if it is empty.
  String? textOf(String selector) {
    final text = _query(selector)?.text.trim();
    return text == null || text.isEmpty ? null : text;
  }

  String? attr(String selector, String name) =>
      _query(selector)?.attributes[name];
}

/// The anime in the answer of the search of the site.
List<CatalogueAnime> parseCatalogue(Map<String, dynamic> json) => [
  for (final anime in json['animes'] ?? const [])
    if (anime case {
      'identifier': final String id,
      'link': final String slug,
      'name': final String title,
    })
      CatalogueAnime(
        animeID: id,
        title: title,
        link: AnimeWorldEndPoints.resolve('/play/$slug.$id'),
        ids: MediaIds(
          anilist: int.tryParse('${anime['anilistId']}'),
          myAnimeList: int.tryParse('${anime['malId']}'),
        ),
        image: switch (anime['image']) {
          final String image => image,
          _ => '',
        },
        isDubbed: '${anime['dub']}' == '1' || title.contains('(ITA)'),
        year: switch (int.tryParse('${anime['year']}')) {
          final year? when year > 0 => '$year',
          _ => null,
        },
        episodes: switch (int.tryParse('${anime['episodes']}')) {
          final count? when count > 0 => count,
          _ => null,
        },
      ),
];
