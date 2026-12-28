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

  static final _episodeTitle = RegExp(r'^Episode (\d+)(?![\d.])');

  /// The images of the episodes of the anime at [link], by number.
  ///
  /// AniList knows only the episodes on the official streaming services, and
  /// their number is only in the title. When it isn't clear which episode an
  /// image belongs to, the image is left out.
  Future<Map<int, String>> getEpisodeImages(String? link) async {
    final id = mediaIdFromLink(link);
    if (id == null) return {};
    const query = r'''
    query($id: Int) {
      Media(id: $id) {
        episodes
        streamingEpisodes {
          title
          thumbnail
          site
        }
        relations {
          edges {
            relationType
            node {
              format
            }
          }
        }
      }
    }
    ''';
    final data = await _request(query, {'id': id});
    final media = data['Media'];
    // The later seasons often have the images of the first one.
    final hasPrequel = (media['relations']?['edges'] ?? const []).any(
      (edge) =>
          edge['relationType'] == 'PREQUEL' &&
          const ['TV', 'ONA'].contains(edge['node']['format']),
    );
    if (hasPrequel) return {};

    final bySite = <String, Map<int, Set<String>>>{};
    for (final episode in media['streamingEpisodes'] ?? const []) {
      final match = _episodeTitle.firstMatch(episode['title'] ?? '');
      final String image = episode['thumbnail'] ?? '';
      if (match == null || image.isEmpty) continue;
      bySite
          .putIfAbsent(episode['site'] ?? '', () => {})
          .putIfAbsent(int.parse(match[1]!), () => {})
          .add(image);
    }
    final int? count = media['episodes'];
    // Otherwise the site counts the episodes of more seasons together.
    bool isThisSeason(Iterable<int> numbers) =>
        numbers.contains(1) &&
        (count == null || numbers.every((n) => n <= count));
    return {
      for (final images in bySite.values)
        if (isThisSeason(images.keys))
          for (final MapEntry(key: number, value: found) in images.entries)
            if (found.length == 1) number: found.single,
    };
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
