import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/anime_details.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/fake_http.dart';
import '../support/site_pages.dart';
import '../support/objectbox.dart';

class _FakeSync implements ProgressSync {
  final calls = <String>[];
  List<String> failures = [];

  @override
  Future<List<String>> planned(AnimeWorldSpecificAnime anime) =>
      _call('planned');

  @override
  Future<List<String>> paused(AnimeWorldSpecificAnime anime) => _call('paused');

  @override
  Future<List<String>> watched(
    AnimeWorldSpecificAnime anime,
    AnimeWorldEpisode episode,
  ) => _call('watched ${episode.title}');

  Future<List<String>> _call(String name) async {
    calls.add(name);
    return failures;
  }
}

void main() {
  if (objectBoxMissing != null) {
    test('AnimeDetails', () {}, skip: objectBoxMissing);
    return;
  }

  late _FakeSync sync;
  late List<String> failed;
  late AnimeDetails details;

  AnimeDetails create() => AnimeDetails(
    url: 'https://www.animeworld.ac/play/titolo.id',
    sync: sync,
    onSyncFailed: failed.addAll,
  );

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 20));

  setUp(() async {
    setUpApp();
    sync = _FakeSync();
    failed = [];
    details = create();
    await details.load();
    await wait();
  });

  tearDown(() {
    details.dispose();
    ObjectBox.store.close();
  });

  test('starts from the first episode', () {
    expect(details.isSaved, isFalse);
    expect(details.lastWatched, isNull);
    expect(details.nextToWatch!.title, '1');
  });

  test('goes on from the last episode of a saved anime', () async {
    details.toggleSaved();
    await wait();
    expect(details.isSaved, isTrue);
    expect(details.nextToWatch!.title, '1');

    details.markWatched(details.episodes[1]);
    await wait();
    expect(details.lastWatched!.title, '12');
    expect(details.nextToWatch!.title, '12');
    expect(sync.calls, ['planned', 'watched 12']);

    details.toggleSaved();
    await wait();
    expect(details.isSaved, isFalse);
    expect(details.nextToWatch!.title, '1');
    expect(sync.calls.last, 'paused');
  });

  test('the last episode may be missing on another server', () async {
    details.toggleSaved();
    details.markWatched(details.episodes[1]);
    await wait();
    final other = details.servers.firstWhere(
      (server) => server.listEpisode.length == 1,
    );
    details.selectServer(other);

    expect(details.server, other);
    expect(details.nextToWatch!.title, '1');
  });

  test('shows the titles and the images of the episodes', () async {
    setUpApp(defaultSite, {
      for (var i = 1; i < 12; i++) i: const EpisodeInfo(),
      1: const EpisodeInfo(title: 'Inizio', image: 'image'),
    });
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    await wait();

    expect(other.hasTitles, isTrue);
    expect(other.episodes.map(other.titleOf), ['Inizio', null]);
    expect(other.episodes.map(other.imageOf), ['image', null]);

    other.removeImage(other.episodes.first);
    expect(other.episodes.map(other.imageOf), [null, null]);
    expect(other.episodes.map(other.titleOf), ['Inizio', null]);
  });

  test('without the other sites the episodes are still there', () async {
    sharedDio.httpClientAdapter = FakeHttp((_) => throw Exception('offline'));
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    await wait();

    expect(other.error, isNull);
    expect(other.hasTitles, isFalse);
    expect(other.episodes.map(other.imageOf), [null, null]);
  });

  test('tells which sites were not updated', () async {
    sync.failures = ['AniList'];
    details.toggleSaved();
    await wait();

    expect(failed, ['AniList']);
  });

  test('an error can be retried', () async {
    var offline = true;
    setUpApp((uri) => offline ? throw Exception('offline') : defaultSite(uri));
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    expect(other.error, isNotNull);
    expect(other.anime, isNull);

    offline = false;
    await other.load();
    expect(other.error, isNull);
    expect(other.anime!.title, 'Titolo');
  });

  test('can be closed while it loads', () async {
    final other = create();
    final loading = other.load();
    other.dispose();

    await expectLater(loading, completes);
  });

  test('a video with two episodes has the titles of both', () async {
    final details = await openDetails(
      body: animePage(otherServer: false, episodes: ['1-2', '3', '4-5', '5.5']),
      episodes: const {
        1: EpisodeInfo(title: 'Uno', image: 'image1'),
        2: EpisodeInfo(title: 'Due', image: 'image2'),
        3: EpisodeInfo(title: 'Tre', image: 'image3'),
        4: EpisodeInfo(title: 'Quattro'),
        5: EpisodeInfo(image: 'image5'),
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(details.episodes.map(details.titleOf).take(4), [
      'Uno / Due',
      'Tre',
      'Quattro',
      null,
    ]);
    expect(details.episodes.map(details.imageOf).take(4), [
      'image1',
      'image3',
      'image5',
      null,
    ]);
  });
}
