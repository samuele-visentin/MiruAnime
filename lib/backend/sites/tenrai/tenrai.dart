import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';

/// An unofficial API that reads the public pages of MyAnimeList, whose own API
/// has nothing about the episodes.
class Tenrai {
  static const _url = 'https://api.tenrai.org/v1';
  static const pageSize = 100;

  final Dio _dio;

  Tenrai({Dio? dio}) : _dio = dio ?? sharedDio;

  /// The page with the episode [number].
  static int pageOf(int number) => (number - 1) ~/ pageSize + 1;

  /// The episodes in a [page] of the anime [id] of MyAnimeList, by number.
  Future<Map<int, EpisodeInfo>> getEpisodes(int id, {int page = 1}) async {
    final response = await _dio.get(
      '$_url/anime/$id/episodes',
      queryParameters: {'page': page},
    );
    return {
      for (final episode in response.data['data'])
        episode['mal_id']: EpisodeInfo(
          title: EpisodeInfo.cleanTitle(episode['title']),
          image: _image(episode['images']?['jpg']?['image_url']),
        ),
    };
  }

  /// The image at [url] in its full size, or null if it is only an icon.
  String? _image(String? url) => url == null || url.contains('/icon-')
      ? null
      : url.replaceFirst(RegExp(r'_large\.jpg$'), '_full.jpg');
}
