import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/online_lists.dart';

import 'app.dart';
import 'fake_http.dart';
import 'site_pages.dart';

/// The anime is never in the list of the user.
class EmptyLibrary extends Fake implements AnimeLibrary {
  @override
  Stream<AnimeDatabase?> watch(String animeID) => Stream.value(null);

  @override
  void markWatched(
    AnimeWorldSpecificAnime anime,
    AnimeWorldEpisode episode, {
    required String url,
  }) {}
}

class NoSync extends Fake implements ProgressSync {
  @override
  Future<List<String>> watched(
    AnimeWorldSpecificAnime anime,
    AnimeWorldEpisode episode,
  ) async => [];
}

/// Loads an anime from the given page, without a database.
Future<AnimeDetails> openDetails({String? body, OnlineLists? lists}) async {
  sharedDio.httpClientAdapter = FakeHttp((_) => json(streamingEpisodes({})));
  AnimeWorldClient.shared = AnimeWorldClient(
    dio: FakeHttp((_) => page(body ?? animePage())).createDio(),
  );
  final details = AnimeDetails(
    url: 'https://www.animeworld.ac/play/titolo.id',
    library: EmptyLibrary(),
    sync: NoSync(),
    lists: lists ?? OnlineLists(sites: []),
  );
  addTearDown(details.dispose);
  await details.load();
  expect(details.error, isNull);
  return details;
}
