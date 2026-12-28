import 'dart:math';

import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/ani_zip/ani_zip.dart';
import 'package:miru_anime/backend/sites/tenrai/tenrai.dart';

typedef _Key = (int? anilist, int? myAnimeList, int last);
typedef _Entry = ({DateTime loadedAt, Map<int, EpisodeInfo> episodes});

/// Finds the titles and the images of the episodes.
///
/// The last anime are kept in memory, to not ask them again every time.
class EpisodeCatalogue {
  static var shared = EpisodeCatalogue();

  static const _validity = Duration(hours: 1);
  static const _maxCached = 20;

  /// The longest series would need many requests, and Tenrai limits them.
  static const _maxTenraiPages = 5;

  /// How many of the latest episodes a site may not have yet.
  static const _maxMissing = 2;

  final _cache = <_Key, _Entry>{};

  /// What is known of the episodes of an anime from 1 to [last], by number.
  ///
  /// It comes in more steps, and each one replaces the one before. It never
  /// throws: what isn't found is left out.
  Stream<Map<int, EpisodeInfo>> load(MediaIds ids, {required int last}) async* {
    final key = (ids.anilist, ids.myAnimeList, last);
    if (_cache[key] case final entry?
        when DateTime.now().difference(entry.loadedAt) < _validity) {
      yield entry.episodes;
      return;
    }

    var hasFailed = false;
    Future<Map<int, EpisodeInfo>> request(
      Future<Map<int, EpisodeInfo>> episodes,
    ) => episodes.onError((_, _) {
      hasFailed = true;
      return {};
    });

    var episodes = await request(AniZip().getEpisodes(ids));
    if (!_reaches(last, episodes)) episodes = {};
    if (episodes.isNotEmpty) yield episodes;

    if (ids.myAnimeList case final id?) {
      final others = <int, EpisodeInfo>{};
      final pages = _incompletePages(episodes, last);
      for (final page in pages) {
        others.addAll(await request(Tenrai().getEpisodes(id, page: page)));
      }
      if (episodes.isNotEmpty ||
          _reaches(min(last, pages.length * Tenrai.pageSize), others)) {
        episodes = {
          for (final number in {...episodes.keys, ...others.keys})
            number: (episodes[number] ?? const EpisodeInfo()).or(
              others[number],
            ),
        };
        yield episodes;
      }
    }

    if (hasFailed) return;
    _cache.remove(key);
    _cache[key] = (loadedAt: DateTime.now(), episodes: episodes);
    if (_cache.length > _maxCached) _cache.remove(_cache.keys.first);
  }

  /// Whether [episodes] go up to about [last]. Otherwise the site may divide the
  /// seasons in another way, and the numbers would be of other episodes.
  bool _reaches(int last, Map<int, EpisodeInfo> episodes) =>
      episodes.containsKey(1) &&
      last - episodes.keys.reduce(max) <= _maxMissing;

  /// The pages of Tenrai with what [episodes] don't have.
  Set<int> _incompletePages(Map<int, EpisodeInfo> episodes, int last) => {
    for (var number = 1; number <= last; number++)
      if (!(episodes[number]?.isComplete ?? false)) Tenrai.pageOf(number),
  }.take(_maxTenraiPages).toSet();
}
