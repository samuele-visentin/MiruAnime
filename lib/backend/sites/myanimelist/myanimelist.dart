import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:oauth2_client/oauth2_client.dart';
import 'package:oauth2_client/oauth2_helper.dart';

class MyAnimeList {
  static var isLogged = false;

  final Dio _dio;

  MyAnimeList({Dio? dio}) : _dio = dio ?? sharedDio;

  static Future<void> getSetting() async {
    isLogged = await AppSettings.readBool(AppSettings.malSetting);
  }

  OAuth2Helper _createHelper() {
    // PKCE is handled here because MyAnimeList only supports the "plain" method,
    // where the challenge is the verifier itself, while the package hashes it.
    final verifier = _randomString(64);
    return OAuth2Helper(
      OAuth2Client(
        authorizeUrl: 'https://myanimelist.net/v1/oauth2/authorize',
        tokenUrl: 'https://myanimelist.net/v1/oauth2/token',
        refreshUrl: 'https://myanimelist.net/v1/oauth2/token',
        redirectUri: 'miruanime://oauth',
        customUriScheme: 'miruanime',
      ),
      clientId: dotenv.get('MAL_ID'),
      grantType: OAuth2Helper.authorizationCode,
      enablePKCE: false,
      authCodeParams: {
        'code_challenge': verifier,
        'code_challenge_method': 'plain',
      },
      accessTokenParams: {'code_verifier': verifier},
    );
  }

  static String _randomString(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return [
      for (var i = 0; i < length; i++) chars[random.nextInt(chars.length)],
    ].join();
  }

  Future<void> logIn() async {
    await _getToken();
    isLogged = true;
    await AppSettings.saveBool(AppSettings.malSetting, true);
  }

  Future<void> logOut() async {
    isLogged = false;
    await AppSettings.saveBool(AppSettings.malSetting, false);
    await _createHelper().removeAllTokens();
  }

  Future<String> _getToken() async {
    final token = (await _createHelper().getToken()).accessToken;
    if (token == null) throw Exception('Failed to get token');
    return token;
  }

  Future<void> updateUserList({
    required int id,
    required MalStatus status,
    int? progress,
  }) async {
    final token = await _getToken();
    await _dio.put<dynamic>(
      'https://api.myanimelist.net/v2/anime/$id/my_list_status',
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          Headers.acceptHeader: Headers.jsonContentType,
          'Authorization': 'Bearer $token',
        },
      ),
      data: {'status': status.value, 'num_watched_episodes': ?progress},
    );
  }
}
