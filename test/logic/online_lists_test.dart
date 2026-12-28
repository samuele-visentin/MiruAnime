import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_lists.dart';

void main() {
  late FakeSite anilist, mal;
  late OnlineLists lists;

  OnlineLists create() => OnlineLists(sites: [anilist.site, mal.site]);
  List<String> titles(AnimeSource source) => [
    for (final anime in lists.lists[source] ?? const <TrackedAnime>[])
      anime.titles.first,
  ];

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    anilist = FakeSite(AnimeSource.anilist, [
      tracked('A', anilist: 1, mal: 10, watched: 3),
    ]);
    mal = FakeSite(AnimeSource.myAnimeList, [
      tracked('A', mal: 10, watched: 5),
      tracked('B', mal: 20),
    ]);
    lists = create();
  });

  test('reads the lists, and not again right after', () async {
    await lists.refresh();
    await lists.refresh();

    expect(titles(AnimeSource.anilist), ['A']);
    expect(titles(AnimeSource.myAnimeList), ['A', 'B']);
    expect(anilist.requests, 1);

    await lists.refresh(isForced: true);
    expect(anilist.requests, 2);
    lists.invalidate();
    await lists.refresh();
    expect(anilist.requests, 3);
  });

  test('finds an anime on every site', () async {
    await lists.refresh();
    final found = lists.find(const MediaIds(anilist: 1, myAnimeList: 10));

    expect(found[AnimeSource.anilist]!.watched, 3);
    expect(found[AnimeSource.myAnimeList]!.watched, 5);
    expect(lists.find(const MediaIds(myAnimeList: 99)), isEmpty);
    expect(lists.find(const MediaIds()), isEmpty);
  });

  test('without a connection it keeps the last lists', () async {
    await lists.refresh();
    mal.error = DioException.connectionError(
      requestOptions: RequestOptions(),
      reason: '',
    );

    // As if the app was opened again.
    lists = create();
    await lists.refresh();

    expect(titles(AnimeSource.myAnimeList), ['A', 'B']);
    final saved = lists.find(const MediaIds(myAnimeList: 10));
    expect(saved[AnimeSource.myAnimeList]!.watched, 5);
    expect(lists.errors.single, contains('connessione'));

    mal.error = null;
    await lists.refresh();
    expect(lists.errors, isEmpty);
  });

  test('a problem with a site does not stop the other', () async {
    anilist.error = Exception();
    await lists.refresh();

    expect(titles(AnimeSource.anilist), isEmpty);
    expect(titles(AnimeSource.myAnimeList), ['A', 'B']);
    expect(lists.errors.single, contains('AniList'));
  });

  test('an access that expired says to log in again', () async {
    await lists.refresh();
    mal
      ..error = const AccountException('Accedi di nuovo a MyAnimeList')
      ..isLogged = true;
    final site = mal.site;
    lists = OnlineLists(
      sites: [
        ListSite(
          source: site.source,
          isLogged: site.isLogged,
          load: () {
            mal.isLogged = false;
            return site.load();
          },
        ),
      ],
    );
    await lists.refresh();

    expect(lists.lists, isEmpty);
    expect(lists.errors, ['Accedi di nuovo a MyAnimeList']);
  });

  test('a list disappears after the logout', () async {
    await lists.refresh();
    mal.isLogged = false;
    await lists.refresh();
    mal.isLogged = true;

    expect(titles(AnimeSource.myAnimeList), isEmpty);
    expect(titles(AnimeSource.anilist), ['A']);
    lists = create();
    mal.error = Exception();
    await lists.refresh();
    expect(titles(AnimeSource.myAnimeList), isEmpty);
  });

  test('records the progress sent by the app', () async {
    await lists.refresh();
    const ids = MediaIds(anilist: 1, myAnimeList: 10);
    lists.record(ids, 12, isCompleted: true);

    for (final anime in lists.find(ids).values) {
      expect(anime.watched, 12);
      expect(anime.status, TrackingStatus.completed);
    }
  });
}
