import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/utils/web_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:oauth2_client/access_token_response.dart';
import 'package:oauth2_client/interfaces.dart';
import 'package:oauth2_client/oauth2_client.dart';

/// A problem with an account, with a message for the user.
class AccountException implements Exception {
  final String message;
  const AccountException(this.message);

  @override
  String toString() => message;
}

/// The access of the user to a site that uses OAuth 2.
///
/// The app only has the client ID of the site: a client secret can't be kept in an
/// app, because anyone can read it from the package.
abstract class AccountSession {
  /// The address where the sites send the user after the login. It must be the
  /// same in the settings of the client on AniList and MyAnimeList.
  static const redirectUri = 'miruanime://oauth';
  static const redirectScheme = 'miruanime';

  final String siteName;

  /// The name of the client ID in the `.env` file.
  final String clientIdKey;

  /// The name of the setting that says if the user is logged in.
  final String settingKey;
  final OAuth2Client client;

  final BaseStorage? _storage;
  final BaseWebAuth? _webAuth;
  final http.Client? httpClient;

  AccountSession({
    required this.siteName,
    required this.clientIdKey,
    required this.settingKey,
    required this.client,
    this._storage,
    this._webAuth,
    this.httpClient,
  });

  var _isLogged = false;
  bool get isLogged => _isLogged;

  Future<void> _setLogged(bool value) async {
    _isLogged = value;
    await AppSettings.saveBool(settingKey, value);
  }

  /// Reads if the user is logged in. The `.env` file must be already loaded.
  Future<void> load() async {
    _isLogged = await AppSettings.readBool(settingKey);
    if (!_isLogged) return;
    try {
      if (!await _hasToken()) await _setLogged(false);
    } on Exception {
      // The storage of the tokens can't be read now: try again at the next update.
    }
  }

  /// The client ID, or null if it isn't in the `.env` file.
  String? get _clientId {
    final id = dotenv.isInitialized
        ? dotenv.maybeGet(clientIdKey)?.trim() ?? ''
        : '';
    // "ID" is the value in .env.example.
    return id.isEmpty || id == 'ID' ? null : id;
  }

  /// A token only works with the client that asked for it: with another client ID,
  /// the user has to log in again.
  TokenStorage _tokens(String clientId) =>
      TokenStorage('${client.tokenUrl}#$clientId', storage: _storage);

  /// The way to show the login page: the browser of the system, that knows the
  /// passwords of the user, or a page for the remote control on televisions.
  BaseWebAuth? get webAuth =>
      _webAuth ?? (Device.isTv ? const TvWebAuth() : null);

  /// Shows the login page and waits for the token.
  Future<AccessTokenResponse> requestToken(String clientId);

  Future<void> logIn() async {
    final clientId = _clientId;
    if (clientId == null) {
      throw AccountException(
        'Questa versione dell\'app non ha l\'ID di $siteName',
      );
    }
    final token = await requestToken(clientId);
    if (token.accessToken == null) {
      throw AccountException('Accesso a $siteName non riuscito');
    }
    await _tokens(clientId).addToken(token);
    await _setLogged(true);
  }

  Future<void> logOut() async {
    await _setLogged(false);
    final clientId = _clientId;
    if (clientId != null) await _tokens(clientId).deleteAllTokens();
  }

  /// Sends a request that needs the token of the user. If the token is no longer
  /// good, the user has to log in again from the settings: the login page is never
  /// shown here, because it would cover the video.
  Future<T> authorized<T>(Future<T> Function(String token) request) async {
    final token = await _accessToken();
    if (token != null) {
      try {
        return await request(token);
      } on DioException catch (error) {
        if (!_isTokenRefused(error.response)) rethrow;
      }
    }
    await logOut();
    throw AccountException('Accedi di nuovo a $siteName');
  }

  /// AniList answers 400 with the message "Invalid token", in place of 401.
  static bool _isTokenRefused(Response<dynamic>? response) =>
      response?.statusCode == 401 ||
      response?.statusCode == 400 &&
          '${response?.data}'.contains('Invalid token');

  /// Whether there is a token, even if it has to be refreshed.
  Future<bool> _hasToken() async {
    final clientId = _clientId;
    if (clientId == null) return false;
    final token = await _tokens(clientId).getToken([]);
    return token != null && (!token.isExpired() || token.hasRefreshToken());
  }

  /// A valid access token, refreshed if needed, or null if the user has to log in
  /// again. It never shows the login page.
  Future<String?> _accessToken() async {
    final clientId = _clientId;
    if (clientId == null) return null;
    final tokens = _tokens(clientId);
    final token = await tokens.getToken([]);
    if (token == null || !token.refreshNeeded()) return token?.accessToken;
    final refreshToken = token.refreshToken;
    if (refreshToken == null) return null;

    final refreshed = await client.refreshToken(
      refreshToken,
      clientId: clientId,
      httpClient: httpClient,
    );
    if (refreshed.isValid()) {
      refreshed.refreshToken ??= refreshToken;
      await tokens.addToken(refreshed);
      return refreshed.accessToken;
    }
    // The site is having problems: the token may still be good later.
    if (refreshed.httpStatusCode >= 500) {
      throw AccountException('$siteName non risponde');
    }
    return null;
  }
}
