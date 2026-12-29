import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/logic/online_lists.dart';

/// The number of an episode: `"12"` -> 12, `"12-13"` -> 13.
int? episodeNumber(String title) => int.tryParse(title.split('-').last.trim());

/// The first and the last number of an episode, that can be more than one in
/// the same video: `"12"` -> 12 and 12, `"12-13"` -> 12 and 13. Null for the
/// others, such as `"12.5"`.
(int first, int last)? episodeRange(String title) => switch (title
    .split('-')
    .map((part) => int.tryParse(part.trim()))
    .toList()) {
  [final number?] => (number, number),
  [final first?, final last?] when first <= last => (first, last),
  _ => null,
};

/// Keeps the lists of the user on AniList and MyAnimeList up to date.
///
/// Every method returns the names of the sites that couldn't be updated, and
/// never throws. The sites where the user isn't logged in are skipped.
class ProgressSync {
  const ProgressSync();

  /// What the user already did on a site doesn't go back to "planned".
  Future<List<String>> planned(AnimeWorldSpecificAnime anime) => _update(
    anime,
    AnilistStatus.planning,
    MalStatus.planning,
    isAllowed: (status) => status == null,
  );

  /// An anime that is finished, or that was abandoned, stays so.
  Future<List<String>> paused(AnimeWorldSpecificAnime anime) => _update(
    anime,
    AnilistStatus.paused,
    MalStatus.paused,
    isAllowed: (status) =>
        status != TrackingStatus.completed && status != TrackingStatus.dropped,
  );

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
    bool Function(TrackingStatus? status)? isAllowed,
  }) async {
    final ids = anime.mediaIds;
    final MediaIds(anilist: anilistId, myAnimeList: malId) = ids;
    final tracked = OnlineLists.shared.find(ids);
    bool canUpdate(AnimeSource source) =>
        isAllowed?.call(tracked[source]?.status) ?? true;
    final failures = await Future.wait([
      if (Anilist.isLogged &&
          anilistId != null &&
          canUpdate(AnimeSource.anilist))
        _failure(
          'AniList',
          Anilist().updateUserDataAnimeStatus(
            id: anilistId,
            status: anilistStatus,
            progress: progress,
          ),
        ),
      if (MyAnimeList.isLogged &&
          malId != null &&
          canUpdate(AnimeSource.myAnimeList))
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
