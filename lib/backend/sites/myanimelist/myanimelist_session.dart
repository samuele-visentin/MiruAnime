import 'dart:math';

import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/account/client_ids.dart';
import 'package:oauth2_client/access_token_response.dart';
import 'package:oauth2_client/oauth2_client.dart';

/// Uses the authorization code grant with PKCE. MyAnimeList gives no client secret
/// to the clients of type "Android", "iOS" and "other".
class MyAnimeListSession extends AccountSession {
  MyAnimeListSession({
    super.clientId = ClientIds.myAnimeList,
    super.storage,
    super.webAuth,
    super.httpClient,
  }) : super(
         siteName: 'MyAnimeList',
         settingKey: AppSettings.malSetting,
         client: OAuth2Client(
           authorizeUrl: 'https://myanimelist.net/v1/oauth2/authorize',
           tokenUrl: 'https://myanimelist.net/v1/oauth2/token',
           redirectUri: AccountSession.redirectUri,
           customUriScheme: AccountSession.redirectScheme,
         ),
       );

  @override
  Future<AccessTokenResponse> requestToken() {
    // PKCE is handled here because MyAnimeList only supports the "plain" method,
    // where the challenge is the verifier itself, while the package hashes it.
    final verifier = _randomString(64);
    return client.getTokenWithAuthCodeFlow(
      clientId: clientId,
      enablePKCE: false,
      authCodeParams: {
        'code_challenge': verifier,
        'code_challenge_method': 'plain',
      },
      accessTokenParams: {'code_verifier': verifier},
      webAuthClient: webAuth,
      httpClient: httpClient,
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
}
