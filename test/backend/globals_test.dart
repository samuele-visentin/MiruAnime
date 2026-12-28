import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/globals/media_link.dart';
import 'package:miru_anime/backend/globals/video_parser/doodstream_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/streamtape_parser.dart';
import 'package:miru_anime/backend/globals/video_url.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';
import 'package:miru_anime/pages/explore_page/genre.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/backend/updater/app_updater.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/pages/user_list_page/sort_filter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_http.dart';

void main() {
  test('paged adds the page to any kind of link', () {
    expect(
      AnimeWorldEndPoints.paged('/genre/action'),
      'https://www.animeworld.ac/genre/action?page=',
    );
    expect(
      AnimeWorldEndPoints.paged('/filter?season=winter'),
      'https://www.animeworld.ac/filter?season=winter&page=',
    );
  });

  test('mediaIdFromLink finds the id wherever it is', () {
    expect(mediaIdFromLink('https://anilist.co/anime/21'), 21);
    expect(mediaIdFromLink('https://anilist.co/anime/21/'), 21);
    expect(mediaIdFromLink('https://myanimelist.net/anime/5/Bebop'), 5);
    expect(mediaIdFromLink('https://anilist.co/'), isNull);
    expect(mediaIdFromLink(null), isNull);
  });

  test('episodeNumber understands double episodes', () {
    expect(episodeNumber('12'), 12);
    expect(episodeNumber('12-13'), 13);
    expect(episodeNumber('Speciale'), isNull);
  });

  test('isNewerVersion compares numbers, not text', () {
    expect(isNewerVersion('v1.10', than: 'v1.9'), isTrue);
    expect(isNewerVersion('v1.9.1', than: 'v1.9'), isTrue);
    expect(isNewerVersion('v1.9.0', than: 'v1.9'), isFalse);
    expect(isNewerVersion('v1.8', than: 'v1.9'), isFalse);
  });

  test('the version is the one of the package', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version: (.+)\+',
      multiLine: true,
    ).firstMatch(pubspec)![1];
    expect(AppUpdater.version, 'v$version');
  });

  test('the update check does not fail without a connection', () async {
    final http = FakeHttp((_) => throw Exception('offline'));

    expect(await AppUpdater(dio: http.createDio()).checkNewVersions(), isFalse);
  });

  test('the address of the video is not altered for the other apps', () {
    const video = 'https://v.it/1.mp4?a=1&b=2';

    expect(Player.browser.addressFor(video), video);
    expect(Player.vlc.addressFor(video), 'vlc://https://v.it/1.mp4?a=1&b=2');
    expect(
      Uri.parse(Player.infuse.addressFor(video)).queryParameters['url'],
      video,
    );
  });

  group('settings', () {
    test('are read as they were saved', () async {
      SharedPreferences.setMockInitialValues({});
      await AppSettings.saveInt(AppSettings.themeSetting, 1);
      await AppSettings.saveBool(AppSettings.malSetting, true);

      expect(await AppSettings.initializeTheme(), TypeTheme.amoled);
      expect(await AppSettings.readBool(AppSettings.malSetting), isTrue);
      expect(await AppSettings.readBool(AppSettings.anilistSetting), isFalse);
    });

    test('fall back to the default if they are not valid', () async {
      SharedPreferences.setMockInitialValues({
        AppSettings.themeSetting: 99,
        AppSettings.malSetting: 'yes',
      });

      expect(await AppSettings.initializeTheme(), TypeTheme.purple);
      expect(await AppSettings.readBool(AppSettings.malSetting), isFalse);
    });
  });

  group('filters', () {
    test('only the standard order is selected at the start', () {
      expect(AnimeWorldFilters().query, '&sort=0');
    });

    test('the genres are always in alphabetical order', () {
      for (final names in [
        [for (final genre in Genre.values) genre.name],
        [
          for (final genre in AnimeWorldFilters().genres.options.skip(1))
            genre.label,
        ],
      ]) {
        expect(names, [...names]..sort());
      }
    });

    test('query has every selected option, until the reset', () {
      final filters = AnimeWorldFilters();
      final genres = filters.genres.options;
      filters.genres.select({genres[1], genres[2]});
      filters.order.select({filters.order.options.last});

      expect(
        filters.query,
        '${genres[1].query}${genres[2].query}${filters.order.options.last.query}',
      );

      filters.reset();
      expect(filters.query, '&sort=0');
    });

    test('years include the current one', () {
      expect(
        AnimeWorldFilters().years.options.map((year) => year.label),
        containsAll(['${DateTime.now().year}', '1990']),
      );
    });

    test('every option has a valid and unique query', () {
      final queries = [
        for (final filter in AnimeWorldFilters().all)
          for (final option in filter.options) option.query,
      ];

      expect(queries, everyElement(matches(r'^&\w+=[^&\s]+$')));
      expect(queries.toSet(), hasLength(queries.length));
    });
  });

  test('the list of the user is sorted without changing the original', () {
    AnimeDatabase anime(String title, String time) => AnimeDatabase(
      animeID: title,
      title: title,
      imgUrl: '',
      animeUrl: '',
      currentEpisode: '1',
      time: time,
      animeIsFinished: false,
      userFinishedToWatch: false,
    );
    final list = List.unmodifiable([
      anime('b', '2026-01-02'),
      anime('A', '2026-01-03'),
      anime('c', '2026-01-01'),
    ]).cast<AnimeDatabase>();
    String sorted(SortType type) => type
        .sort(mergeLists(list, const {}, const {}))
        .map((anime) => anime.title)
        .join();

    expect(sorted(SortType.recent), 'Abc');
    expect(sorted(SortType.oldest), 'cbA');
    expect(sorted(SortType.az), 'Abc');
    expect(sorted(SortType.za), 'cbA');
  });

  group('AniList cast', () {
    String answer({required bool hasNextPage}) =>
        '''
      {"data": {"Media": {"characters": {
        "pageInfo": {"hasNextPage": $hasNextPage},
        "edges": [{"role": "MAIN", "node": {
          "name": {"full": "Luffy"}, "image": {"large": null}}}]}}}}''';

    test('sends the id as a number', () async {
      final http = FakeHttp((_) => json(answer(hasNextPage: false)));

      final cast = await Anilist(dio: http.createDio())
          .getCastAnime('https://anilist.co/anime/21');

      expect(cast.single.animeCharName, 'Luffy');
      expect(http.requests.single.data['variables'], {'id': 21, 'page': 1});
    });

    test('stops after a few pages', () async {
      final http = FakeHttp((_) => json(answer(hasNextPage: true)));

      final cast = await Anilist(dio: http.createDio())
          .getCastAnime('https://anilist.co/anime/21');

      expect(cast, hasLength(4));
    });

    test('is empty without a link', () async {
      expect(await Anilist().getCastAnime(null), isEmpty);
    });
  });

  group('AniList episode images', () {
    Future<Map<int, String>> parse(
      Map<String, String> episodes, {
      int? count,
      String? prequelFormat,
    }) => Anilist(
      dio: FakeHttp(
        (_) => json(
          streamingEpisodes(
            episodes,
            count: count,
            prequelFormat: prequelFormat,
          ),
        ),
      ).createDio(),
    ).getEpisodeImages('https://anilist.co/anime/21');

    test('are found by the number in the title', () async {
      expect(await parse({'Episode 1 - A': 'a', 'Episode 12': 'b'}), {
        1: 'a',
        12: 'b',
      });
    });

    test('are left out if the number is not clear', () async {
      expect(
        await parse({
          'Episode 1 - A': 'a',
          'Episode 2.5 - Recap': 'b',
          'Special 3': 'c',
          'Episode 4 - One': 'd',
          'Episode 4 - Another': 'e',
          'Episode 5': '',
        }),
        {1: 'a'},
      );
    });

    test('are left out if they may be of the previous season', () async {
      const episodes = {'Episode 1': 'a', 'Episode 2': 'b'};

      expect(await parse(episodes, prequelFormat: 'TV'), isEmpty);
      expect(await parse(episodes, prequelFormat: 'OVA'), hasLength(2));
    });

    test('are left out if there are more than the episodes', () async {
      const episodes = {'Episode 1': 'a', 'Episode 2': 'b'};

      expect(await parse(episodes, count: 1), isEmpty);
      expect(await parse(episodes, count: 2), hasLength(2));
    });

    test('are left out if they start from another season', () async {
      expect(await parse({'Episode 13': 'a', 'Episode 14': 'b'}), isEmpty);
    });

    test('are empty without a link', () async {
      expect(await Anilist().getEpisodeImages(null), isEmpty);
    });
  });

  group('video servers', () {
    test('DoodStream', () async {
      sharedDio.httpClientAdapter = FakeHttp(
        (request) => request.uri.path.startsWith('/pass_md5')
            ? page('https://cdn.it/video~')
            : page(r"$.get('/pass_md5/123/token99', function(){})"),
      );

      final video = await DoodstreamParser().getUrl('https://dood.so/e/1');

      expect(
        video.urlVideo,
        matches(r'^https://cdn\.it/video~\w{10}\?token=token99&expiry=\d+$'),
      );
    });

    test('Streamtape', () async {
      sharedDio.httpClientAdapter = FakeHttp(
        (_) => page(
          "getElementById('robotlink').innerHTML = '//streamtape.com/get'"
          "+ ('xcd_video?id=1').substring(3);",
        ),
      );

      final video = await StreamtapeParser().getUrl('https://s.it/e/1', '');

      expect(video.urlVideo, 'https://streamtape.com/get_video?id=1');
    });

    test('a page that has changed gives a clear error', () {
      sharedDio.httpClientAdapter = FakeHttp((_) => page('<html></html>'));

      expect(
        DoodstreamParser().getUrl('https://dood.so/e/1'),
        throwsA(
          isA<VideoUrlException>().having(
            (error) => error.message,
            'message',
            contains('DoodStream'),
          ),
        ),
      );
    });
  });
}
