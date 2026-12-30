import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/app_data.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/database/found_anime.dart';
import 'package:miru_anime/backend/database/image_cache_files.dart';
import 'package:miru_anime/backend/database/watch_progress.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Library extends Fake implements AnimeLibrary {
  @override
  Set<String> savedIDs = {'saved'};

  @override
  void removeAll() => savedIDs = {};
}

class _Session extends Fake implements AccountSession {
  @override
  bool isLogged = true;

  @override
  Future<void> logOut() async => isLogged = false;
}

class _Files extends Fake implements ImageCacheFiles {
  @override
  Future<void> clear() async {}
}

class _Images extends Fake implements BaseCacheManager {
  var isEmpty = false;

  @override
  Future<void> emptyCache() async => isEmpty = true;
}

const _ids = MediaIds(anilist: 1);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  late _Library library;
  late _Session session;
  late _Images images;
  late AppData data;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      AppSettings.themeSetting: 1,
      AppSettings.playerSetting: Player.vlc.index,
      AppSettings.anilistSetting: true,
    });
    await CustomPlayer.getSetting();
    CachedNetworkImageProvider.defaultCacheManager = images = _Images();
    library = _Library();
    session = _Session();
    data = AppData(library: library, sessions: [session], images: _Files());
    const progress = WatchProgress('3', position: Duration(minutes: 5));
    await progress.save('saved');
    await progress.save('other');
    await FoundAnime.save(_ids, const [
      CatalogueAnime(animeID: 'a', title: 'A', link: '/play/a', ids: _ids),
    ]);
  });

  test(
    'clearing the cache keeps the list, its progress and the settings',
    () async {
      await data.clearTemporary();

      expect(await WatchProgress.load('other'), isNull);
      expect(await FoundAnime.load(_ids), isNull);
      expect(images.isEmpty, isTrue);

      final progress = await WatchProgress.load('saved');
      expect(progress!.episode, '3');
      expect(progress.position, const Duration(minutes: 5));
      expect(library.savedIDs, {'saved'});
      expect(session.isLogged, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppSettings.themeSetting), 1);
      expect(prefs.getInt(AppSettings.playerSetting), Player.vlc.index);
      expect(prefs.getBool(AppSettings.anilistSetting), isTrue);
    },
  );

  test('removing everything leaves nothing', () async {
    await data.clearAll();

    expect(library.savedIDs, isEmpty);
    expect(session.isLogged, isFalse);
    expect(images.isEmpty, isTrue);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(CustomPlayer.player, Player.values.first);
  });
}
