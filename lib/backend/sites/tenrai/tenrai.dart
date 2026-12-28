import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/globals/media_link.dart';

/// An unofficial API that reads the public pages of MyAnimeList, whose own API
/// has no images of the episodes.
class Tenrai {
  static const _url = 'https://api.tenrai.org/v1';

  /// The longest series, with 40 episodes per page, would need dozens of
  /// requests, and their episodes are often numbered in another way.
  static const _maxPages = 10;

  static final _episodeTitle = RegExp(r'^Episode (\d+)$');

  final Dio _dio;

  Tenrai({Dio? dio}) : _dio = dio ?? sharedDio;

  /// The images of the episodes of the anime at [link], a page of MyAnimeList,
  /// by number. It is empty when it isn't clear which episode they belong to.
  Future<Map<int, String>> getEpisodeImages(String? link) async {
    final id = mediaIdFromLink(link);
    if (id == null) return {};
    final episodes = <int, String?>{};
    var pages = 1;
    for (var page = 1; page <= pages; page++) {
      final response = await _dio.get(
        '$_url/anime/$id/videos/episodes',
        queryParameters: {'page': page},
      );
      pages = response.data['pagination']['last_visible_page'];
      if (pages > _maxPages) return {};
      for (final episode in response.data['data']) {
        final match = _episodeTitle.firstMatch(episode['episode'] ?? '');
        if (match == null) return {};
        final number = int.parse(match[1]!);
        if (episodes.containsKey(number)) return {};
        episodes[number] = _image(episode['images']?['jpg']?['image_url']);
      }
    }
    // With a gap, the following episodes may have the wrong number.
    final isComplete = episodes.keys.every((n) => n <= episodes.length);
    return {
      if (isComplete)
        for (final MapEntry(key: number, value: image) in episodes.entries)
          number: ?image,
    };
  }

  /// The image at [url] in its full size, or null if it is only an icon.
  String? _image(String? url) => url == null || url.contains('/icon-')
      ? null
      : url.replaceFirst(RegExp(r'_large\.jpg$'), '_full.jpg');
}
