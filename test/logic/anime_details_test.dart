import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/anime_details.dart';

import '../support/app.dart';
import '../support/fake_http.dart';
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

  test('shows the images of the episodes that have one', () async {
    setUpApp(defaultSite, {'Episode 1': 'image'});
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    await wait();

    expect(other.episodes.map(other.imageOf), ['image', null]);

    other.removeImage(other.episodes.first);
    expect(other.episodes.map(other.imageOf), [null, null]);
  });

  test('prefers the images of MyAnimeList', () async {
    sharedDio.httpClientAdapter = FakeHttp(
      (request) => json(
        request.uri.host == 'api.tenrai.org'
            ? '''
              {"pagination": {"last_visible_page": 1}, "data": [
                {"episode": "Episode 1", "images": {"jpg": {"image_url": "mal"}}}
              ]}'''
            : streamingEpisodes({'Episode 1': 'anilist'}),
      ),
    );
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    await wait();

    expect(other.episodes.map(other.imageOf), ['mal', null]);
  });

  test('without images the episodes are still there', () async {
    sharedDio.httpClientAdapter = FakeHttp((_) => throw Exception('offline'));
    final other = create();
    addTearDown(other.dispose);
    await other.load();
    await wait();

    expect(other.error, isNull);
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
}
