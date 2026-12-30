import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_session.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist_session.dart';

import '../support/fake_http.dart';

/// The user is logged in with a token that is always good.
class _Anilist extends Fake implements AnilistSession {
  @override
  Future<T> authorized<T>(Future<T> Function(String token) request) =>
      request('t');
}

class _MyAnimeList extends Fake implements MyAnimeListSession {
  @override
  Future<T> authorized<T>(Future<T> Function(String token) request) =>
      request('t');
}

void main() {
  test('reads the list of AniList', () async {
    final before = Anilist.session;
    addTearDown(() => Anilist.session = before);
    Anilist.session = _Anilist();
    Map<String, dynamic> entry(int id, String status) => {
      'status': status,
      'progress': 3,
      'updatedAt': 1700000000,
      'media': {
        'id': id,
        'idMal': id == 1 ? 10 : null,
        'title': {'romaji': 'Romaji $id', 'english': null},
        'coverImage': {'extraLarge': 'image', 'large': 'small'},
      },
    };
    final http = FakeHttp((request) {
      final isViewer = '${request.data['query']}'.contains('Viewer');
      return json(
        jsonEncode({
          'data': isViewer
              ? {
                  'Viewer': {'id': 7},
                }
              : {
                  'MediaListCollection': {
                    'lists': [
                      {
                        'entries': [entry(1, 'CURRENT'), entry(2, 'DROPPED')],
                      },
                      // Made by the user, with an anime of the other.
                      {
                        'entries': [entry(1, 'CURRENT')],
                      },
                    ],
                  },
                },
        }),
      );
    });

    final list = await Anilist(dio: http.createDio()).getUserList();

    expect(list.map((anime) => anime.titles.single), ['Romaji 1', 'Romaji 2']);
    expect(list.first.ids.myAnimeList, 10);
    expect(list.first.watched, 3);
    expect(list.last.status, TrackingStatus.dropped);
    expect(http.requests.last.data['variables'], {'user': 7});
    expect(http.requests.last.headers['Authorization'], 'Bearer t');
  });

  test('reads all the pages of the list of MyAnimeList', () async {
    final before = MyAnimeList.session;
    addTearDown(() => MyAnimeList.session = before);
    MyAnimeList.session = _MyAnimeList();
    final http = FakeHttp((request) {
      final isFirst = request.uri.queryParameters['offset'] == '0';
      return json(
        jsonEncode({
          'data': [
            {
              'node': {
                'id': isFirst ? 1 : 2,
                'title': 'Titolo',
                'alternative_titles': {'en': isFirst ? 'Title' : ''},
              },
              'list_status': {
                'status': isFirst ? 'plan_to_watch' : 'completed',
                'num_episodes_watched': 12,
                'updated_at': '2026-01-02T10:00:00+00:00',
              },
            },
          ],
          'paging': {if (isFirst) 'next': 'https://api.myanimelist.net/next'},
        }),
      );
    });

    final list = await MyAnimeList(dio: http.createDio()).getUserList();

    expect(list.map((anime) => anime.ids.myAnimeList), [1, 2]);
    expect(list.map((anime) => anime.titles), [
      ['Titolo', 'Title'],
      ['Titolo'],
    ]);
    expect(list.first.status, TrackingStatus.planning);
    expect(list.last.status, TrackingStatus.completed);
    expect(http.requests.map((request) => request.method), ['GET', 'GET']);
  });

  group('AnimeWorld', () {
    late List<String> searches;
    late Set<String> goodTokens;
    late int pages;

    AnimeWorldScraper scraper(Map<String, List<(String, int)>> results) {
      searches = [];
      pages = 0;
      goodTokens = {'t1', 't2'};
      return AnimeWorldScraper(
        client: AnimeWorldClient(
          dio: FakeHttp((request) {
            if (request.uri.path == '/') {
              pages++;
              return page('<meta id="csrf-token" name="x" content="t$pages">');
            }
            if (!goodTokens.contains(request.headers['CSRF-Token'])) {
              return page('Errore');
            }
            final title = request.uri.queryParameters['keyword']!;
            searches.add(title);
            return json(
              jsonEncode({
                'animes': [
                  for (final (name, id) in results[title] ?? const [])
                    {
                      'name': name,
                      'link': 'slug',
                      'identifier': name,
                      'malId': id,
                      'anilistId': null,
                    },
                ],
              }),
            );
          }).createDio(),
        ),
      );
    }

    const ids = MediaIds(myAnimeList: 10);

    test('finds the versions of an anime by its ID', () async {
      final found = await scraper({
        'Titolo': [('Sub', 10), ('Altro', 11)],
        'Titolo (ITA)': [('Dub', 10), ('Sub', 10)],
      }).findAnime(['Titolo'], ids);

      expect(found.map((anime) => anime.title), ['Sub', 'Dub']);
      expect(found.first.link, 'https://www.animeworld.ac/play/slug.Sub');
      expect(pages, 1);
    });

    test('tries with the start of the title if there is nothing', () async {
      final found = await scraper({
        'Titolo': [('Seconda stagione', 10)],
      }).findAnime(['Titolo: Sottotitolo'], ids);

      expect(found.single.title, 'Seconda stagione');
      expect(searches.last, 'Titolo');
    });

    test('finds a season that has only a number', () async {
      final found = await scraper({
        'Black Clover': [('Black Clover', 9)],
        'Black Clover 2': [
          ('Black Clover 2', 10),
          ('Black Clover 2 (ITA)', 10),
        ],
      }).findAnime(['Black Clover 2nd Season', 'Black Clover Season 2'], ids);

      expect(found.map((anime) => anime.title), [
        'Black Clover 2',
        'Black Clover 2 (ITA)',
      ]);
      expect(searches, isNot(contains('Black Clover')));
    });

    test('an anime that is not there is not replaced', () async {
      final found = await scraper({
        'Titolo': [('Titolo', 99)],
      }).findAnime(['Titolo'], ids);

      expect(found, isEmpty);
    });

    test('asks for another token when the first expires', () async {
      final site = scraper({
        'Titolo': [('Sub', 10)],
      });
      await site.searchCatalogue('Titolo');
      goodTokens = {'t2'};

      expect(await site.searchCatalogue('Titolo'), hasLength(1));
      expect(pages, 2);
    });

    test('says when the site does not answer', () {
      final site = AnimeWorldScraper(
        client: AnimeWorldClient(
          dio: FakeHttp(
            (request) => throw DioException.connectionError(
              requestOptions: request,
              reason: '',
            ),
          ).createDio(),
        ),
      );

      expect(site.findAnime(['Titolo'], ids), throwsA(isA<DioException>()));
    });
  });
}
