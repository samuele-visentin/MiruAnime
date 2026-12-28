import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/parser.dart';

import '../support/site_pages.dart';

List<String> titles(List<Anime> list) => [for (final a in list) a.title];

void main() {
  group('home page', () {
    test('finds every section', () {
      final home = parseHomePage(homePage());

      expect(titles(home.all), ['all', 'all-2']);
      expect(titles(home.subITA), ['sub']);
      expect(titles(home.dubbed), ['dub']);
      expect(titles(home.trending), ['trending']);
      expect(titles(home.ongoing), ['ongoing']);
      expect(titles(home.newAdded), ['added']);
      expect(titles(home.upcoming), ['upcoming']);
      expect(home.upcomingTitle, 'Prossime uscite · Inverno 2027');
      expect(home.sliders.single.thumbnail, 'https://img.site/slide.jpg');
      expect(home.sliders.single.description, 'La trama');
      expect(home.all.first.description, isNull);
    });

    test('keeps the order of the rankings', () {
      final home = parseHomePage(homePage());

      expect(home.topAnime.map(titles), [
        ['day-1', 'day-2'],
        ['week-1', 'week-2'],
        ['month-1', 'month-2'],
      ]);
      expect(home.topAnime.first.map((anime) => anime.rank), ['1', '2']);
    });

    test('recommends the anime of the site and then the trending ones', () {
      Anime anime(String title) =>
          Anime(title: title, link: '/$title', thumbnail: '');
      AnimeWorldHomePage home(List<String> sliders, List<String> trending) =>
          AnimeWorldHomePage(
            sliders: sliders.map(anime).toList(),
            trending: trending.map(anime).toList(),
            topAnime: const [],
            all: const [],
            subITA: const [],
            dubbed: const [],
            ongoing: const [],
            newAdded: const [],
            upcoming: const [],
            upcomingTitle: '',
          );

      expect(titles(home(['a'], ['b', 'a', 'c']).recommended), ['a', 'b', 'c']);
      expect(
        home([], [for (var i = 0; i < 20; i++) '$i']).recommended,
        hasLength(8),
      );
    });

    test('makes the links absolute', () {
      final home = parseHomePage(
        homePage(
          tabs: [
            '<div class="content">'
                '${item('a', href: '/play/a')}'
                '${item('b', href: 'https://www.animeworld.ac/play/b')}'
                '</div>',
          ],
        ),
      );

      expect(home.all.map((anime) => anime.link), [
        'https://www.animeworld.ac/play/a',
        'https://www.animeworld.ac/play/b',
      ]);
      expect(home.ongoing.single.link, startsWith('https://'));
    });

    test('a missing section does not affect the others', () {
      final home = parseHomePage(
        homePage(tabs: [], withOngoing: false, withUpcoming: false),
      );

      expect(home.all, isEmpty);
      expect(home.trending, isEmpty);
      expect(home.ongoing, isEmpty);
      expect(home.upcoming, isEmpty);
      expect(titles(home.newAdded), ['added']);
      expect(home.topAnime, hasLength(3));
    });

    test('finds the upcoming anime by the title of their section', () {
      final home = parseHomePage('''
        <div id="main"><div class="content">
          <div class="widget"><div class="widget-title">
            <a class="more">Guarda tutto</a>
            <div class="title">Uscite Inverno 2027</div></div>
            <div class="widget-body"><div class="film-list">
              <div class="item"><div class="inner">
                <a class="name" href="/play/a">Primo</a></div></div>
            </div></div></div>
        </div></div>''');

      expect(titles(home.upcoming), ['Primo']);
      expect(home.upcomingTitle, 'Prossime uscite · Inverno 2027');
    });

    test('recognizes the tabs by name when their order changes', () {
      final home = parseHomePage(homePage(tabs: namedTabs));

      expect(titles(home.all), ['all']);
      expect(titles(home.subITA), ['sub']);
      expect(titles(home.trending), ['trending']);
      expect(home.dubbed, isEmpty);
    });

    test('skips an anime without a link', () {
      final home = parseHomePage(
        homePage(
          tabs: [
            '<div class="content">'
                '<div class="item"><div class="inner"><a class="name">x</a></div></div>'
                '${item('good')}</div>',
          ],
        ),
      );

      expect(titles(home.all), ['good']);
    });

    test('fails when nothing is left', () {
      expect(
        () => parseHomePage('<html></html>'),
        throwsA(isA<AnimeWorldException>()),
      );
    });
  });

  group('anime page', () {
    final url = Uri.parse('https://www.animeworld.ac/play/titolo.AbC12/ep1');

    test('reads the details', () {
      final anime = parseAnimePage(animePage(), url);

      expect(anime.title, 'Titolo');
      expect(anime.image, 'https://img.site/cover.jpg');
      expect(anime.description, 'Una lunga storia');
      expect(anime.info.categoria, 'Anime');
      expect(anime.info.audio.url, '/filter?language=jp');
      expect(anime.info.studio.map((e) => e.name), ['A', 'B']);
      expect(anime.info.voto, '8.5 / 10');
      expect(anime.info.views, '1.234');
      expect(anime.state, AnimeState.finish);
      expect(anime.comment.token, 'token');
      expect(anime.comment.commentId, '77');
      expect(titles(anime.simili), ['simile']);
      expect(titles(anime.correlati), ['correlato']);
      expect(anime.nextEpisode, isEmpty);
    });

    test('takes the id from the address if the page does not have it', () {
      expect(parseAnimePage(animePage(), url).animeID, 'AbC12');
    });

    test('puts the server of the site first and skips the unknown ones', () {
      final servers = parseAnimePage(animePage(), url).servers;

      expect(servers.map((server) => server.name), [
        ServerName.animeworld,
        ServerName.streamtape,
      ]);
    });

    test('skips broken episodes and recognizes the last one', () {
      final episodes = parseAnimePage(
        animePage(),
        url,
      ).servers.first.listEpisode;

      expect(episodes.map((e) => e.title), ['1', '12']);
      expect(episodes.map((e) => e.isFinal), [false, true]);
      expect(episodes.first.referer, 'https://www.animeworld.ac/play/x/a1');
    });

    test('a missing detail does not shift the others', () {
      final anime = parseAnimePage(animePage(without: 'Studio'), url);

      expect(anime.info.studio, isEmpty);
      expect(anime.info.voto, '8.5 / 10');
      expect(anime.info.numberEpisode, '12');
      expect(anime.state, AnimeState.finish);
    });

    test('uses the positions if there are no labels', () {
      final anime = parseAnimePage(animePage(labels: false), url);

      expect(anime.info.voto, '8.5 / 10');
      expect(anime.state, AnimeState.finish);
    });

    test('fails if the page is not about an anime', () {
      expect(
        () => parseAnimePage('<html></html>', url),
        throwsA(isA<AnimeWorldException>()),
      );
    });
  });

  test('a list has unique titles and the number of pages', () {
    final data = parseAnimeList(listPage(['a', 'a', 'b'], maxPage: 7));

    expect(titles(data.list), ['a', 'b']);
    expect(data.maxPage, 7);
  });

  test('a list without the number of pages has only one', () {
    expect(parseAnimeList(listPage(['a'])).maxPage, 1);
  });

  test('news with missing parts are still shown', () {
    final news = parseNews('''
      <div class="post-list"><div class="item row">
        <a href="/news/1"></a><div class="title"> Titolo </div>
      </div></div>''').news.single;

    expect(news.title, 'Titolo');
    expect(news.url, 'https://www.animeworld.ac/news/1');
    expect(news.img, isEmpty);
  });

  test('upcoming anime are empty for the lists that are missing', () {
    final upcoming = parseUpcomingAnime(
      '<div class="film-listnext">${item('tv')}</div>',
    );

    expect(titles(upcoming.tv), ['tv']);
    expect(upcoming.movie, isEmpty);
  });

  group('comments', () {
    // The site used other tags in the past.
    String comment(String text, {String tag = 'div'}) =>
        '''
      <div class="widget comment-wrapper"><img class="comment-author-image" src="i.jpg">
        <div class="comment-author-name"><a>Mario</a></div>
        <$tag class="comment-date">ieri alle 12</$tag>
        <$tag class="comment-content">$text</$tag></div>''';

    test('are read whatever their tags are', () {
      for (final tag in ['div', 'span']) {
        expect(parseComments(comment('Ciao', tag: tag)).single.text, 'Ciao');
      }
    });

    test('keep the emoji, that are images, and the names of the users', () {
      final text = parseComments(
        comment('Bello <img class="emoji" alt="😂" src="e.png"> <a>@Luigi</a>'),
      ).single.text;

      expect(text, 'Bello 😂 @Luigi');
    });

    test('without text are hidden', () {
      final comments = parseComments(comment('Bello  davvero') + comment(' '));

      expect(comments.single.text, 'Bello davvero');
      expect(comments.single.name, 'Mario');
      expect(comments.single.time, 'ieri');
    });
  });
}
