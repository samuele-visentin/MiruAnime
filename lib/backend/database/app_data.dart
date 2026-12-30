import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/database/found_anime.dart';
import 'package:miru_anime/backend/database/image_cache_files.dart';
import 'package:miru_anime/backend/database/saved_media_ids.dart';
import 'package:miru_anime/backend/database/watch_progress.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything that the app keeps on the device.
class AppData {
  final AnimeLibrary? _library;
  final List<AccountSession>? _sessions;
  final ImageCacheFiles _images;

  const AppData({
    this._library,
    this._sessions,
    this._images = const ImageCacheFiles(),
  });

  AnimeLibrary get library => _library ?? AnimeLibrary();

  /// How many bytes the cache takes. Only the images count: the rest is a few lines
  /// of text.
  Future<int> cacheSize() => _images.size();

  /// Removes what can be downloaded again, and the last episodes of the anime that
  /// aren't in the list of the user. The list and its progress stay.
  Future<void> clearTemporary() async {
    await WatchProgress.forgetExcept(library.savedIDs);
    await SavedMediaIds.clear();
    await FoundAnime.clear();
    await _clearSiteAndImages();
  }

  /// Brings the app back to how it was when installed. The accounts are only
  /// disconnected: their lists on the sites don't change.
  Future<void> clearAll() async {
    library.removeAll();
    for (final session in _sessions ?? [Anilist.session, MyAnimeList.session]) {
      await session.logOut();
    }
    await (await SharedPreferences.getInstance()).clear();
    await CustomPlayer.getSetting();
    await _clearSiteAndImages();
  }

  Future<void> _clearSiteAndImages() async {
    await OnlineLists.shared.clear();
    AnimeWorldClient.shared = AnimeWorldClient();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await CachedNetworkImageProvider.defaultCacheManager.emptyCache();
    await _images.clear();
  }
}
