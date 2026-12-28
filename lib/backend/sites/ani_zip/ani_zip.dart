import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';

/// A free API that puts together the episodes of AniDB and TheTVDB, by the IDs of
/// AniList and MyAnimeList.
class AniZip {
  static const _url = 'https://api.ani.zip/mappings';

  /// The languages of the titles, from the preferred one.
  static const _languages = ['it', 'en'];

  final Dio _dio;

  AniZip({Dio? dio}) : _dio = dio ?? sharedDio;

  /// The episodes of an anime by number. It is empty if the site doesn't know it.
  Future<Map<int, EpisodeInfo>> getEpisodes(MediaIds ids) async {
    final query = switch (ids) {
      MediaIds(:final myAnimeList?) => {'mal_id': myAnimeList},
      MediaIds(:final anilist?) => {'anilist_id': anilist},
      _ => null,
    };
    if (query == null) return {};
    final response = await _dio.get(
      _url,
      queryParameters: query,
      options: Options(
        validateStatus: (status) => status == 200 || status == 404,
      ),
    );
    if (response.statusCode == 404) return {};
    final Map<String, dynamic> episodes = response.data['episodes'] ?? const {};
    return {
      for (final MapEntry(:key, value: episode) in episodes.entries)
        // The special episodes have a letter, like "S1".
        ?int.tryParse(key): EpisodeInfo(
          title: _title(episode['title']),
          image: episode['image'],
        ),
    };
  }

  String? _title(Map<String, dynamic>? titles) => _languages
      .map((language) => EpisodeInfo.cleanTitle(titles?[language]))
      .nonNulls
      .firstOrNull;
}
