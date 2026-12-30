import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';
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

/// Loads an anime from the given page, without a database. ani.zip has the given
/// [episodes].
Future<AnimeDetails> openDetails({
  String? body,
  OnlineLists? lists,
  Map<int, EpisodeInfo> episodes = const {},
  EpisodeCatalogue? catalogue,
  FakeImages? images,
}) async {
  CachedNetworkImageProvider.defaultCacheManager = images ?? FakeImages();
  EpisodeCatalogue.shared = catalogue ?? EpisodeCatalogue();
  sharedDio.httpClientAdapter = FakeHttp(
    (request) => json(
      request.uri.host == 'api.ani.zip'
          ? aniZipEpisodes(episodes)
          : '{"data": []}',
    ),
  );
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
  // The episodes are shown with their titles.
  while (catalogue == null && details.isPreparing) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return details;
}
