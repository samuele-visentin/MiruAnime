import 'package:miru_anime/backend/globals/media_link.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';

/// The number of an episode: `"12"` -> 12, `"12-13"` -> 13.
int? episodeNumber(String title) => int.tryParse(title.split('-').last.trim());

/// Keeps the lists of the user on AniList and MyAnimeList up to date.
///
/// Every method returns the names of the sites that couldn't be updated, and
/// never throws. The sites where the user isn't logged in are skipped.
class ProgressSync {
  const ProgressSync();

  Future<List<String>> planned(AnimeWorldSpecificAnime anime) =>
      _update(anime, AnilistStatus.planning, MalStatus.planning);

  Future<List<String>> paused(AnimeWorldSpecificAnime anime) =>
      _update(anime, AnilistStatus.paused, MalStatus.paused);

  Future<List<String>> watched(
    AnimeWorldSpecificAnime anime,
    AnimeWorldEpisode episode,
  ) {
    final completed = anime.isCompletedBy(episode);
    return _update(
      anime,
      completed ? AnilistStatus.completed : AnilistStatus.current,
      completed ? MalStatus.completed : MalStatus.current,
      progress: episodeNumber(episode.title),
    );
  }

  Future<List<String>> _update(
    AnimeWorldSpecificAnime anime,
    AnilistStatus anilistStatus,
    MalStatus malStatus, {
    int? progress,
  }) async {
    final anilistId = mediaIdFromLink(anime.anilistLink);
    final malId = mediaIdFromLink(anime.myanimelistLink);
    final failures = await Future.wait([
      if (Anilist.isLogged && anilistId != null)
        _failure(
          'AniList',
          Anilist().updateUserDataAnimeStatus(
            id: anilistId,
            status: anilistStatus,
            progress: progress,
          ),
        ),
      if (MyAnimeList.isLogged && malId != null)
        _failure(
          'MyAnimeList',
          MyAnimeList().updateUserList(
            id: malId,
            status: malStatus,
            progress: progress,
          ),
        ),
    ]);
    return failures.nonNulls.toList();
  }

  Future<String?> _failure(String site, Future<void> update) async {
    try {
      await update;
      return null;
    } catch (_) {
      return site;
    }
  }
}
