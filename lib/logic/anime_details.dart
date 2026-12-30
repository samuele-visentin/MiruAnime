import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/found_anime.dart';
import 'package:miru_anime/backend/database/saved_media_ids.dart';
import 'package:miru_anime/backend/database/watch_progress.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/anime_cast.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';
import 'package:miru_anime/logic/episode_groups.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';

/// Thrown when an anime of an online list is not on AnimeWorld.
class AnimeNotFoundException implements Exception {
  /// Those with a similar name.
  final List<Anime> similar;
  const AnimeNotFoundException([this.similar = const []]);
}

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

  /// The anime of an online list, that has to be found on AnimeWorld.
  final ListedAnime? _listed;

  /// Asks the user which version of the [_listed] anime to open, if there are
  /// more. Null if the user doesn't want any.
  final Future<CatalogueAnime?> Function(List<CatalogueAnime> versions)?
  _chooseVersion;

  /// If there are neither [url] nor [listed], a random anime is shown.
  AnimeDetails({
    this._url,
    this._listed,
    String? cover,
    this._chooseVersion,
    AnimeWorldScraper? scraper,
    AnimeLibrary? library,
    this._sync = const ProgressSync(),
    this.onSyncFailed,
    OnlineLists? lists,
  }) : _cover = cover ?? _listed?.cover,
       _lists = lists ?? OnlineLists.shared,
       _scraper = scraper ?? AnimeWorldScraper(),
       _library = library ?? AnimeLibrary() {
    _lists.addListener(_notify);
  }

  AnimeWorldSpecificAnime? _anime;
  Object? _error;
  AnimeDatabase? _saved;
  WatchProgress? _progress;
  int _server = 0;

  /// The version chosen by the user, that is not asked again after an error.
  String? _chosenID;
  bool _disposed = false;
  StreamSubscription<AnimeDatabase?>? _subscription;
  final _comments = <String, Future<List<UserComment>>>{};
  Future<List<AnimeCast>>? _cast;
  Map<int, EpisodeInfo> _episodeInfo = const {};
  final _brokenImages = <String>{};

  /// How long the episodes wait for their titles and images.
  static const _maxWait = Duration(milliseconds: 1500);

  /// How many images are loaded before the episodes are shown: more or less a screen.
  static const _firstImages = 8;

  Timer? _waiting;
  var _isPreparing = false;
  var _showsImages = false;
  var _showsTitles = false;

  /// Whether the episodes still wait for what goes with them, to appear together.
  bool get isPreparing => _isPreparing;

  /// Whether every episode has the space for an image, or for a title. It is decided
  /// when they appear, and then nothing moves.
  bool get showsImages => _showsImages;
  bool get showsTitles => _showsTitles;

  /// Null until the address of the random anime is known.
  String? get url => _url;

  /// Null until it is loaded.
  AnimeWorldSpecificAnime? get anime => _anime;
  Object? get error => _error;

  /// The poster of the online list, if the anime was opened from there.
  String? _cover;

  /// The image at the top of the page.
  String get cover => _cover ?? _anime?.image ?? '';

  /// Goes back to the image of the site if the one of the list doesn't load.
  void onCoverFailed() {
    if (_cover == null || _anime == null) return;
    _cover = null;
    _notify();
  }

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
    final start = episodeRange(episodes.firstOrNull?.title ?? '')?.$1;
    final range = episodeRange(episode.title);
    if (start != 1 || range == null) return null;
    final (first, last) = range;
    if (first == last) return _episodeInfo[first];
    // A video with more episodes: all their titles, and the first image.
    final infos = [_episodeInfo[first], _episodeInfo[last]].nonNulls;
    final titles = infos.map((info) => info.title).nonNulls.toSet();
    return EpisodeInfo(
      title: titles.isEmpty ? null : titles.join(' / '),
      image: infos.map((info) => info.image).nonNulls.firstOrNull,
    );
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
      final anime = await _loadPage();
      if (anime == null) return;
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

  /// Null if the user went back.
  Future<AnimeWorldSpecificAnime?> _loadPage() async {
    final listed = _listed;
    if (listed == null || _url != null) {
      return _scraper.getSpecificAnimePage(
        _url ??= await _scraper.getRandomAnime(),
      );
    }
    if (await FoundAnime.load(listed.ids) case final versions?) {
      try {
        final anime = await _loadVersion(versions);
        final ids = anime?.mediaIds ?? const MediaIds();
        if (ids.isEmpty || ids.matches(listed.ids)) return anime;
      } catch (_) {
        // The site may have changed its address. If the connection is missing,
        // the search fails too, and what was found is kept.
      }
      _url = null;
    }
    final versions = await _scraper.findAnime(listed.titles, listed.ids);
    if (versions.isEmpty) {
      throw AnimeNotFoundException(
        // Without them there is still the rest of the page.
        await _scraper
            .findSimilar(listed.titles)
            .onError((_, _) => const <Anime>[]),
      );
    }
    await FoundAnime.save(listed.ids, versions);
    return _loadVersion(versions);
  }

  Future<AnimeWorldSpecificAnime?> _loadVersion(
    List<CatalogueAnime> versions,
  ) async {
    if (_disposed) return null;
    final version =
        versions.where((version) => version.animeID == _chosenID).firstOrNull ??
        (versions.length == 1
            ? versions.single
            : await _chooseVersion?.call(versions));
    if (version == null) return null;
    _chosenID = version.animeID;
    final anime = await _scraper.getSpecificAnimePage(version.link);
    _url = version.link;
    return anime;
  }

  /// Shows the episodes. If they are [isLate], what is still missing has its space.
  void _settle({bool isLate = false}) {
    _waiting?.cancel();
    if (!_isPreparing || _disposed) return;
    _isPreparing = false;
    _showsImages = isLate || hasImages;
    _showsTitles = isLate || hasTitles;
    _notify();
  }

  /// Loads the images of the first episodes that the page shows.
  Future<void> _loadImages() async {
    final next = nextToWatch;
    final group = groupEpisodes(episodes)
        .where((group) => group.episodes.contains(next))
        .firstOrNull;
    final urls = (group?.episodes ?? episodes)
        .take(_firstImages)
        .map(imageOf)
        .nonNulls
        .toSet();
    if (urls.isEmpty) return;
    final images = CachedNetworkImageProvider.defaultCacheManager;
    await Future.wait([
      for (final url in urls)
        Future.sync(() => images.getSingleFile(url))
            .then<void>((_) {}, onError: (_) {}),
    ]);
  }

  Future<void> _loadEpisodeInfo(AnimeWorldSpecificAnime anime) async {
    final numbers = episodes
        .map((episode) => episodeRange(episode.title)?.$2)
        .nonNulls;
    _showsImages = hasImages;
    _showsTitles = hasTitles;
    if (numbers.isEmpty) return;
    _isPreparing = true;
    _waiting?.cancel();
    _waiting = Timer(_maxWait, () => _settle(isLate: true));
    var hasStarted = false;
    final catalogue = EpisodeCatalogue.shared.load(
      anime.mediaIds,
      last: numbers.reduce(max),
    );
    await for (final info in catalogue) {
      if (_disposed) return;
      _episodeInfo = info;
      if (hasImages && !hasStarted) {
        hasStarted = true;
        _loadImages().then((_) => _settle()).ignore();
      }
      if (!_isPreparing) _notify();
    }
    if (_disposed || hasStarted) return;
    await _loadImages();
    _settle();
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
    _waiting?.cancel();
    _disposed = true;
    _subscription?.cancel();
    _lists.removeListener(_notify);
    super.dispose();
  }
}
