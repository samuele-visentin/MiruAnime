import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist_session.dart';

class MyAnimeList {
  static var session = MyAnimeListSession();
  static bool get isLogged => session.isLogged;

  final Dio _dio;

  MyAnimeList({Dio? dio}) : _dio = dio ?? sharedDio;

  static const _pageSize = 1000;
  static const _maxPages = 20;

  /// The anime in the list of the user.
  Future<List<TrackedAnime>> getUserList() => session.authorized((token) async {
    final result = <TrackedAnime>[];
    for (var page = 0; page < _maxPages; page++) {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.myanimelist.net/v2/users/@me/animelist',
        queryParameters: {
          'fields': 'list_status,alternative_titles',
          'limit': _pageSize,
          'offset': page * _pageSize,
          // Otherwise some anime of the list are left out without saying it.
          'nsfw': true,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final body = response.data!;
      for (final item in body['data']) {
        final node = item['node'];
        final status = item['list_status'];
        final String english = node['alternative_titles']?['en'] ?? '';
        final picture = node['main_picture'];
        result.add(
          TrackedAnime(
            ids: MediaIds(myAnimeList: node['id']),
            titles: {
              node['title'] as String,
              if (english.isNotEmpty) english,
            }.toList(),
            image: picture?['large'] ?? picture?['medium'] ?? '',
            status: switch (status['status']) {
              'completed' => TrackingStatus.completed,
              'plan_to_watch' => TrackingStatus.planning,
              'on_hold' => TrackingStatus.paused,
              'dropped' => TrackingStatus.dropped,
              _ => TrackingStatus.current,
            },
            watched: status['num_episodes_watched'] ?? 0,
            updated:
                DateTime.tryParse(status['updated_at'] ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
          ),
        );
      }
      if (body['paging']?['next'] == null) break;
    }
    return result;
  });

  Future<void> updateUserList({
    required int id,
    required MalStatus status,
    int? progress,
  }) async {
    await session.authorized(
      (token) => _dio.put<dynamic>(
        'https://api.myanimelist.net/v2/anime/$id/my_list_status',
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: {
            Headers.acceptHeader: Headers.jsonContentType,
            'Authorization': 'Bearer $token',
          },
        ),
        data: {'status': status.value, 'num_watched_episodes': ?progress},
      ),
    );
  }
}
