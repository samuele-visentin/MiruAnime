import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/globals/media_link.dart';
import 'package:miru_anime/backend/models/anime_cast.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_client.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_status.dart';
import 'package:oauth2_client/oauth2_helper.dart';

class Anilist {
  static const _url = 'https://graphql.anilist.co/';

  /// Characters are sorted by popularity and requested 25 at a time: this limit
  /// avoids dozens of requests for the longest series.
  static const _maxCastPages = 4;

  static var isLogged = false;

  final Dio _dio;

  Anilist({Dio? dio}) : _dio = dio ?? sharedDio;

  static Future<void> getSetting() async {
    isLogged = await AppSettings.readBool(AppSettings.anilistSetting);
  }

  OAuth2Helper _createHelper() => OAuth2Helper(
    AnilistClient(customUriScheme: 'miruanime'),
    clientId: dotenv.get('ANILIST_ID'),
    clientSecret: dotenv.get('ANILIST_SECRET'),
    grantType: OAuth2Helper.implicitGrant,
    enablePKCE: false,
    enableState: true,
    accessTokenHeaders: {
      Headers.acceptHeader: Headers.jsonContentType,
      Headers.contentTypeHeader: Headers.jsonContentType,
    },
  );

  Future<void> logIn() async {
    await _getToken();
    isLogged = true;
    await AppSettings.saveBool(AppSettings.anilistSetting, true);
  }

  Future<void> logOut() async {
    isLogged = false;
    await AppSettings.saveBool(AppSettings.anilistSetting, false);
    await _createHelper().removeAllTokens();
  }

  Future<String> _getToken() async {
    final token = (await _createHelper().getToken()).accessToken;
    if (token == null) throw Exception('Failed to get token');
    return token;
  }

  Future<void> updateUserDataAnimeStatus({
    required int id,
    required AnilistStatus status,
    int? progress,
  }) async {
    const query = r'''
    mutation ($mediaId: Int, $status: MediaListStatus, $progress: Int) {
      SaveMediaListEntry (mediaId: $mediaId, status: $status, progress: $progress) {
        id
      }
    }
    ''';
    await _request(query, {
      'mediaId': id,
      'status': status.value,
      'progress': ?progress,
    }, token: await _getToken());
  }

  /// The most popular characters of the anime at [link].
  Future<List<AnimeCast>> getCastAnime(String? link) async {
    final id = mediaIdFromLink(link);
    if (id == null) return [];
    const query = r'''
    query($id: Int, $page: Int) {
      Media(id: $id) {
        characters(page: $page, perPage: 25, sort: FAVOURITES_DESC) {
          pageInfo {
            hasNextPage
          }
          edges {
            node {
              name {
                full
              }
              image {
                large
              }
            }
            role
          }
        }
      }
    }
    ''';
    final cast = <AnimeCast>[];
    for (var page = 1; page <= _maxCastPages; page++) {
      final data = await _request(query, {'id': id, 'page': page});
      final characters = data['Media']['characters'];
      for (final edge in characters['edges']) {
        cast.add(
          AnimeCast(
            animeCharImg: edge['node']['image']['large'] ?? '',
            animeCharName: edge['node']['name']['full'] ?? '',
            role: edge['role'] ?? '',
          ),
        );
      }
      if (characters['pageInfo']['hasNextPage'] != true) break;
    }
    return cast;
  }

  /// Sends a GraphQL request and returns its `data`.
  Future<Map<String, dynamic>> _request(
    String query,
    Map<String, dynamic> variables, {
    String? token,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _url,
      options: Options(
        contentType: Headers.jsonContentType,
        headers: {
          Headers.acceptHeader: Headers.jsonContentType,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
      data: {'query': query, 'variables': variables},
    );
    return response.data!['data'] as Map<String, dynamic>;
  }
}
