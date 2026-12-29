import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/found_anime.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_details.dart';
import '../support/fake_http.dart';
import '../support/fake_lists.dart';
import '../support/site_pages.dart';

void main() {
  /// The page of the site has the same.
  const ids = MediaIds(anilist: 21);
  late FakeHttp site;

  /// What the site finds, as pairs of an ID and the last part of an address.
  late List<(String id, String link)> results;
  late bool isOnline;
  late Set<String> removed;

  int searches() =>
      site.requests.where((request) => request.method == 'POST').length;
  Iterable<String> pages() => site.requests
      .map((request) => request.uri.path)
      .where((path) => path.startsWith('/play'));

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    results = [('a', 'uno')];
    isOnline = true;
    removed = {};
    sharedDio.httpClientAdapter = FakeHttp((_) => json('{"data": []}'));
    site = FakeHttp((request) {
      if (!isOnline) throw Exception('offline');
      if (request.method == 'POST') {
        return json(
          jsonEncode({
            'animes': [
              for (final (id, link) in results)
                {
                  'name': 'Titolo $id',
                  'link': link,
                  'identifier': id,
                  'anilistId': 21,
                },
            ],
          }),
        );
      }
      if (removed.any(request.uri.path.contains)) {
        return json('{}', status: 404);
      }
      return page(
        request.uri.path == '/'
            ? '<meta name="csrf-token" content="t">'
            : animePage(),
      );
    });
    AnimeWorldClient.shared = AnimeWorldClient(dio: site.createDio());
  });

  AnimeDetails open({
    MediaIds ids = ids,
    Future<CatalogueAnime?> Function(List<CatalogueAnime>)? choose,
  }) {
    final details = AnimeDetails(
      listed: mergeLists(const [], {
        AnimeSource.anilist: [
          tracked('Titolo', anilist: ids.anilist, mal: ids.myAnimeList),
        ],
      }, const {}).single,
      chooseVersion: choose,
      library: EmptyLibrary(),
      sync: NoSync(),
      lists: OnlineLists(sites: []),
    );
    addTearDown(details.dispose);
    return details;
  }

  test('an anime is searched only the first time', () async {
    final first = open();
    await first.load();
    expect(first.anime!.title, 'Titolo');
    expect(first.url, contains('uno'));
    final before = searches();
    expect(before, greaterThan(0));

    final second = open();
    await second.load();
    expect(second.anime, isNotNull);
    expect(second.url, first.url);
    expect(searches(), before);
  });

  test('a link that does not work any more is searched again', () async {
    await open().load();
    final before = searches();
    removed = {'uno'};
    results = [('a', 'due')];

    final details = open();
    await details.load();
    expect(details.error, isNull);
    expect(details.url, contains('due'));
    expect(searches(), greaterThan(before));
    expect((await FoundAnime.load(ids))!.single.link, contains('due'));
  });

  test('a link that opens another anime is searched again', () async {
    const other = MediaIds(anilist: 99);
    await FoundAnime.save(other, const [
      CatalogueAnime(
        animeID: 'a',
        title: 'Titolo',
        link: 'https://www.animeworld.ac/play/uno',
        ids: other,
      ),
    ]);
    // The page has the ID 21, and the site finds nothing for 99.
    final details = open(ids: other);
    await details.load();

    expect(searches(), greaterThan(0));
    expect(details.anime, isNull);
    expect(details.error, isA<AnimeNotFoundException>());
  });

  test('without connection the link is kept', () async {
    await open().load();
    isOnline = false;
    final details = open();
    await details.load();
    expect(details.error, isNotNull);
    expect(details.error, isNot(isA<AnimeNotFoundException>()));
    expect(await FoundAnime.load(ids), isNotNull);

    isOnline = true;
    final before = searches();
    await details.load();
    expect(details.anime, isNotNull);
    expect(searches(), before);
  });

  test('an anime that is not on the site is searched every time', () async {
    results = [];
    final details = open();
    await details.load();
    expect(details.error, isA<AnimeNotFoundException>());
    expect(await FoundAnime.load(ids), isNull);

    results = [('a', 'uno')];
    await details.load();
    expect(details.error, isNull);
    expect(details.anime, isNotNull);
  });

  test('the user chooses among the versions, also when remembered', () async {
    results = [('sub', 'sub'), ('dub', 'dub')];
    final asked = <int>[];
    Future<CatalogueAnime?> choose(List<CatalogueAnime> versions) async {
      asked.add(versions.length);
      return versions.last;
    }

    await open(choose: choose).load();
    final before = searches();
    final details = open(choose: choose);
    await details.load();

    expect(details.url, contains('dub'));
    expect(asked, [2, 2]);
    expect(searches(), before);
  });

  test('the version is not asked again after an error', () async {
    results = [('sub', 'sub'), ('dub', 'dub')];
    removed = {'dub'};
    var asked = 0;
    final details = open(
      choose: (versions) async {
        asked++;
        return versions.last;
      },
    );
    await details.load();
    expect(details.error, isNotNull);

    removed = {};
    await details.load();
    expect(details.url, contains('dub'));
    expect(asked, 1);
  });

  test('nothing is loaded if the user chooses no version', () async {
    results = [('sub', 'sub'), ('dub', 'dub')];
    final details = open(choose: (_) async => null);
    await details.load();

    expect(details.anime, isNull);
    expect(details.error, isNull);
    expect(pages(), isEmpty);
  });

  group('what was found', () {
    const both = MediaIds(anilist: 1, myAnimeList: 2);
    const version = CatalogueAnime(
      animeID: 'a',
      title: 'Titolo',
      link: '/play/a',
      ids: both,
    );

    test('is known by the ID of each site', () async {
      await FoundAnime.save(both, const [version]);

      for (final ids in const [
        both,
        MediaIds(anilist: 1),
        MediaIds(myAnimeList: 2),
      ]) {
        final found = (await FoundAnime.load(ids))!.single;
        expect(found.animeID, 'a');
        expect(found.title, 'Titolo');
        expect(found.link, '/play/a');
      }
      expect(await FoundAnime.load(const MediaIds(anilist: 2)), isNull);
      expect(await FoundAnime.load(const MediaIds()), isNull);
    });

    test('is searched again after a month', () async {
      Future<void> saveAt(Duration ago) async =>
          SharedPreferences.setMockInitialValues({
            'found/anilist/1': jsonEncode({
              'time': DateTime.now().subtract(ago).millisecondsSinceEpoch,
              'versions': [
                {'id': 'a', 'title': 'Titolo', 'link': '/play/a'},
              ],
            }),
          });
      await saveAt(const Duration(days: 29));
      expect(await FoundAnime.load(both), isNotNull);
      await saveAt(const Duration(days: 31));
      expect(await FoundAnime.load(both), isNull);
    });

    test('is ignored if it can not be read', () async {
      SharedPreferences.setMockInitialValues({'found/anilist/1': '[]'});
      expect(await FoundAnime.load(both), isNull);
    });
  });
}
