import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist_session.dart';

class MyAnimeList {
  static var session = MyAnimeListSession();
  static bool get isLogged => session.isLogged;

  final Dio _dio;

  MyAnimeList({Dio? dio}) : _dio = dio ?? sharedDio;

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
