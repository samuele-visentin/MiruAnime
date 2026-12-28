import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the IDs on AniList and MyAnimeList of the anime of AnimeWorld, to know
/// which ones are also in the online lists.
abstract final class SavedMediaIds {
  static const _prefix = 'ids/';

  /// The IDs by the one of AnimeWorld. They are empty for the anime that aren't on
  /// the other sites.
  static Future<Map<String, MediaIds>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys())
        if (key.startsWith(_prefix))
          if (prefs.getStringList(key) case [final anilist, final mal])
            key.substring(_prefix.length): MediaIds(
              anilist: int.tryParse(anilist),
              myAnimeList: int.tryParse(mal),
            ),
    };
  }

  static Future<void> save(String animeID, MediaIds ids) async =>
      (await SharedPreferences.getInstance()).setStringList(
        '$_prefix$animeID',
        ['${ids.anilist ?? ''}', '${ids.myAnimeList ?? ''}'],
      );

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix)) await prefs.remove(key);
    }
  }
}
