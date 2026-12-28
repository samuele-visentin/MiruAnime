import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/account/client_ids.dart';
import 'package:oauth2_client/access_token_response.dart';
import 'package:oauth2_client/oauth2_client.dart';

/// Uses the implicit grant of AniList, that needs no client secret. There is no
/// refresh token: when the token expires, the user has to log in again.
class AnilistSession extends AccountSession {
  AnilistSession({
    super.clientId = ClientIds.anilist,
    super.storage,
    super.webAuth,
  }) : super(
         siteName: 'AniList',
         settingKey: AppSettings.anilistSetting,
         client: OAuth2Client(
           authorizeUrl: 'https://anilist.co/api/v2/oauth/authorize',
           tokenUrl: 'https://anilist.co/api/v2/oauth/authorize',
           // The implicit grant of AniList takes no redirect_uri parameter: it uses
           // the address in the settings of the client.
           redirectUri: '',
           customUriScheme: AccountSession.redirectScheme,
         ),
       );

  @override
  Future<AccessTokenResponse> requestToken() async {
    final token = await client.getTokenWithImplicitGrantFlow(
      clientId: clientId,
      webAuthClient: webAuth,
    );
    // With this grant, the package doesn't save when the token expires.
    final expiresIn = token.expiresIn;
    if (expiresIn != null) {
      token.respMap['expiration_date'] = DateTime.now()
          .add(Duration(seconds: expiresIn))
          .millisecondsSinceEpoch;
    }
    return token;
  }
}
