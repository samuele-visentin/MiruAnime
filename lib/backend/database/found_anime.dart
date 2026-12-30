import 'dart:convert';

import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers which anime of AnimeWorld are those of the online lists, to not look for
/// them every time.
abstract final class FoundAnime {
  static const _prefix = 'found/';

  /// After this time they are searched again: there may be a dubbed version.
  static const _lifetime = Duration(days: 30);

  static List<String> _keysOf(MediaIds ids) => [
    if (ids.anilist case final id?) '${_prefix}anilist/$id',
    if (ids.myAnimeList case final id?) '${_prefix}mal/$id',
  ];

  /// The versions of the anime, subbed and dubbed, or null if it has to be searched.
  static Future<List<CatalogueAnime>?> load(MediaIds ids) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keysOf(ids)) {
      final data = prefs.getString(key);
      if (data == null) continue;
      try {
        final {'time': int time, 'versions': List<dynamic> versions} =
            jsonDecode(data) as Map<String, dynamic>;
        final saved = DateTime.fromMillisecondsSinceEpoch(time);
        if (DateTime.now().difference(saved) > _lifetime) continue;
        final found = [
          for (final version in versions)
            CatalogueAnime(
              animeID: version['id'],
              title: version['title'],
              link: version['link'],
              ids: ids,
              image: version['image'] ?? '',
              isDubbed: version['dub'] ?? false,
              year: version['year'],
              episodes: version['episodes'],
            ),
        ];
        // Saved before the app showed the posters to choose from.
        if (found.length > 1 &&
            versions.any((version) => version['image'] == null)) {
          continue;
        }
        if (found.isNotEmpty) return found;
      } catch (_) {
        // Written by another version of the app.
      }
    }
    return null;
  }

  static Future<void> save(MediaIds ids, List<CatalogueAnime> versions) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      'time': DateTime.now().millisecondsSinceEpoch,
      'versions': [
        for (final version in versions)
          {
            'id': version.animeID,
            'title': version.title,
            'link': version.link,
            'image': version.image,
            'dub': version.isDubbed,
            'year': version.year,
            'episodes': version.episodes,
          },
      ],
    });
    for (final key in _keysOf(ids)) {
      await prefs.setString(key, data);
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix)) await prefs.remove(key);
    }
  }
}
