import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/saved_media_ids.dart';
import 'package:miru_anime/backend/database/watch_progress.dart';
import 'package:miru_anime/backend/models/anime_cast.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';
import 'package:miru_anime/logic/online_lists.dart';

/// The state of the page of an anime.
class AnimeDetails extends ChangeNotifier {
  String? _url;
  final AnimeWorldScraper _scraper;
  final AnimeLibrary _library;
  final ProgressSync _sync;
  final OnlineLists _lists;

  /// Called with the names of the sites where the list of the user couldn't be
  /// updated.
  final void Function(List<String> sites)? onSyncFailed;

  /// If [url] is null, a random anime is shown.
  AnimeDetails({
    this._url,
    AnimeWorldScraper? scraper,
    AnimeLibrary? library,
    this._sync = const ProgressSync(),
    this.onSyncFailed,
    OnlineLists? lists,
  }) : _lists = lists ?? OnlineLists.shared,
       _scraper = scraper ?? AnimeWorldScraper(),
       _library = library ?? AnimeLibrary() {
    _lists.addListener(_notify);
  }

  AnimeWorldSpecificAnime? _anime;
  Object? _error;
  AnimeDatabase? _saved;
  WatchProgress? _progress;
  int _server = 0;
  bool _disposed = false;
  StreamSubscription<AnimeDatabase?>? _subscription;
  final _comments = <String, Future<List<UserComment>>>{};
  Future<List<AnimeCast>>? _cast;
  Map<int, EpisodeInfo> _episodeInfo = const {};
  final _brokenImages = <String>{};

  /// Null until the address of the random anime is known.
  String? get url => _url;

  /// Null until it is loaded.
  AnimeWorldSpecificAnime? get anime => _anime;
  Object? get error => _error;

  /// Whether the anime is in the list of the user.
  bool get isSaved => _saved != null;

  List<AnimeWorldServer> get servers => _anime?.servers ?? const [];

  /// Null if the anime has no episodes.
  AnimeWorldServer? get server => servers.elementAtOrNull(_server);
  List<AnimeWorldEpisode> get episodes => server?.listEpisode ?? const [];

  /// How many episodes the user has watched for the online lists.
  int get _watchedOnline {
    final anime = _anime;
    if (anime == null) return 0;
    return _lists
        .find(anime.mediaIds)
        .values
        .fold(0, (most, tracked) => max(most, tracked.watched));
  }

  /// The last episode watched for the online lists, if it comes after the one on
  /// the device. The app sends an episode to the lists as soon as it is opened: with
  /// the same episode, the user may still have to finish it.
  AnimeWorldEpisode? get _aheadOnline {
    final online = _watchedOnline;
    if (online == 0) return null;
    final local = _lastOnDevice;
    if (local != null && online <= (episodeNumber(local.title) ?? online)) {
      return null;
    }
    // The site may not have the latest ones yet.
    return episodes
        .where(
          (episode) => (episodeNumber(episode.title) ?? online + 1) <= online,
        )
        .lastOrNull;
  }

  bool get _isLastFinished =>
      _aheadOnline != null || (_progress?.isFinished ?? false);

  /// The last episode that the user watched, here or elsewhere, if the
  /// current server has it.
  AnimeWorldEpisode? get lastWatched => _aheadOnline ?? _lastOnDevice;

  AnimeWorldEpisode? get _lastOnDevice => episodes
      .where(
        (episode) =>
            episode.title == (_progress?.episode ?? _saved?.currentEpisode),
      )
      .firstOrNull;

  /// The episode to start from: the last one or, if the user finished it, the
  /// following.
  AnimeWorldEpisode? get nextToWatch {
    final last = lastWatched;
    if (last == null) return episodes.firstOrNull;
    if (!_isLastFinished) return last;
    return episodes.elementAtOrNull(episodes.indexOf(last) + 1) ?? last;
  }

  /// Whether the user has already started [nextToWatch], without finishing it.
  bool get isResuming => lastWatched != null && !_isLastFinished;

  /// Where the user left [episode].
  Duration positionOf(AnimeWorldEpisode episode) => switch (_progress) {
    WatchProgress(isFinished: false, :final position) && final progress
        when progress.episode == episode.title =>
      position,
    _ => Duration.zero,
  };

  EpisodeInfo? _infoOf(AnimeWorldEpisode episode) {
    // Otherwise the sites may count the episodes in different ways.
    final startsFromOne = int.tryParse(episodes.firstOrNull?.title ?? '') == 1;
    return startsFromOne ? _episodeInfo[int.tryParse(episode.title)] : null;
  }

  /// The title of [episode], or null if only its number is known.
  String? titleOf(AnimeWorldEpisode episode) => _infoOf(episode)?.title;

  bool get hasTitles => episodes.any((episode) => titleOf(episode) != null);

  /// The image of [episode], or null if there is none.
  String? imageOf(AnimeWorldEpisode episode) {
    final image = _infoOf(episode)?.image;
    return _brokenImages.contains(image) ? null : image;
  }

  bool get hasImages => episodes.any((episode) => imageOf(episode) != null);

  /// Goes back to the plain look for [episode], whose image can't be loaded.
  void removeImage(AnimeWorldEpisode episode) {
    if (imageOf(episode) case final image?) _brokenImages.add(image);
    _notify();
  }

  Future<void> load() async {
    _error = null;
    _notify();
    try {
      final url = _url ??= await _scraper.getRandomAnime();
      final anime = await _scraper.getSpecificAnimePage(url);
      final progress = await WatchProgress.load(anime.animeID);
      if (_disposed) return;
      _anime = anime;
      _progress = progress;
      _server = 0;
      _subscription = _library.watch(anime.animeID).listen((saved) {
        _saved = saved;
        _notify();
      });
      _loadEpisodeInfo(anime);
      SavedMediaIds.save(anime.animeID, anime.mediaIds);
      _lists.refresh();
    } catch (error) {
      _error = error;
    }
    _notify();
  }

  Future<void> _loadEpisodeInfo(AnimeWorldSpecificAnime anime) async {
    final numbers = episodes
        .map((episode) => int.tryParse(episode.title))
        .nonNulls;
    if (numbers.isEmpty) return;
    final catalogue = EpisodeCatalogue.shared.load(
      anime.mediaIds,
      last: numbers.reduce(max),
    );
    await for (final info in catalogue) {
      if (_disposed) return;
      _episodeInfo = info;
      _notify();
    }
  }

  void selectServer(AnimeWorldServer server) {
    _server = servers.indexOf(server);
    _notify();
  }

  void toggleSaved() {
    final anime = _anime!;
    if (isSaved) {
      _library.remove(anime.animeID);
      _progress = null;
      WatchProgress.forget(anime.animeID);
      _report(_sync.paused(anime));
    } else {
      _library.add(anime, url: _url!);
      _report(_sync.planned(anime));
    }
  }

  void markWatched(AnimeWorldEpisode episode) {
    _setProgress(WatchProgress(episode.title, position: positionOf(episode)));
    _library.markWatched(_anime!, episode, url: _url!);
    if (episodeNumber(episode.title) case final number?) {
      _lists.record(
        _anime!.mediaIds,
        number,
        isCompleted: _anime!.isCompletedBy(episode),
      );
    }
    _report(_sync.watched(_anime!, episode));
  }

  /// Remembers that the user is at [position] of [episode].
  void saveProgress(
    AnimeWorldEpisode episode,
    Duration position,
    Duration duration,
  ) => _setProgress(WatchProgress.at(episode, position, duration));

  void _setProgress(WatchProgress progress) {
    _progress = progress;
    progress.save(_anime!.animeID);
    _notify();
  }

  Future<void> _report(Future<List<String>> update) async {
    final sites = await update;
    _lists.invalidate();
    if (sites.isNotEmpty) onSyncFailed?.call(sites);
  }

  /// The comments of [episode], or of the whole anime if it is null.
  ///
  /// Those already loaded are reused, but a failed request is repeated.
  Future<List<UserComment>> comments([AnimeWorldEpisode? episode]) {
    final key = episode?.title ?? '';
    return _comments[key] ??= _scraper
        .getComment(_anime!.comment, episode?.commentID ?? '', episode?.referer)
        .onError((Object error, stackTrace) {
          _comments.remove(key);
          Error.throwWithStackTrace(error, stackTrace);
        });
  }

  /// The characters of the anime. A failed request is repeated.
  Future<List<AnimeCast>> cast() => _cast ??= Anilist()
      .getCastAnime(_anime!.anilistLink)
      .onError((Object error, stackTrace) {
        _cast = null;
        Error.throwWithStackTrace(error, stackTrace);
      });

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _lists.removeListener(_notify);
    super.dispose();
  }
}
