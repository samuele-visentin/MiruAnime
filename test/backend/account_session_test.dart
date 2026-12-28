import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:miru_anime/backend/database/app_settings.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_session.dart';
import 'package:miru_anime/backend/sites/anilist/anilist_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/mal_status.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist_session.dart';
import 'package:oauth2_client/interfaces.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_http.dart';

void main() {
  late _MemoryStorage storage;

  void useIds(String env) => dotenv.loadFromString(envString: env);

  setUp(() {
    storage = _MemoryStorage();
    SharedPreferences.setMockInitialValues({});
    useIds('ANILIST_ID=11\nMAL_ID=22');
  });

  group('AniList', () {
    _FakeBrowser browser({int expiresIn = 1000}) => _FakeBrowser(
      (uri) =>
          'miruanime://oauth#access_token=ani&token_type=Bearer'
          '&expires_in=$expiresIn&state=${uri.queryParameters['state']}',
    );

    test('logs in with the client ID only', () async {
      final page = browser();
      final session = AnilistSession(storage: storage, webAuth: page);
      await session.logIn();

      final url = page.opened.single;
      expect(url.host, 'anilist.co');
      expect(url.queryParameters.keys, {'response_type', 'client_id', 'state'});
      expect(url.queryParameters['response_type'], 'token');
      expect(url.queryParameters['client_id'], '11');
      expect(page.callbackSchemes.single, 'miruanime');
      expect(session.isLogged, isTrue);
      expect(await session.authorized((token) async => token), 'ani');
      expect(await AppSettings.readBool(AppSettings.anilistSetting), isTrue);
    });

    test('asks to log in again when the token expires', () async {
      final page = browser(expiresIn: 1);
      final session = AnilistSession(storage: storage, webAuth: page);
      await session.logIn();

      await expectLater(
        session.authorized((token) async => token),
        throwsA(isA<AccountException>()),
      );
      expect(session.isLogged, isFalse);
      // The login page must not appear by itself.
      expect(page.opened, hasLength(1));
    });

    test('refuses an answer with another state', () async {
      final session = AnilistSession(
        storage: storage,
        webAuth: _FakeBrowser(
          (_) => 'miruanime://oauth#access_token=ani&state=other',
        ),
      );
      await expectLater(session.logIn(), throwsException);
      expect(session.isLogged, isFalse);
    });

    test('logs out when the site refuses the token', () async {
      Anilist.session = AnilistSession(storage: storage, webAuth: browser());
      addTearDown(() => Anilist.session = AnilistSession());
      await Anilist.session.logIn();
      final site = FakeHttp(
        (_) => ResponseBody.fromString(
          '{"errors": [{"message": "Invalid token"}]}',
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      await expectLater(
        Anilist(dio: site.createDio())
            .updateUserDataAnimeStatus(id: 1, status: AnilistStatus.current),
        throwsA(isA<AccountException>()),
      );
      expect(site.requests.single.headers['Authorization'], 'Bearer ani');
      expect(Anilist.isLogged, isFalse);
    });

    test('stays logged in after other errors', () async {
      final session = AnilistSession(storage: storage, webAuth: browser());
      await session.logIn();
      final site = FakeHttp((_) => ResponseBody.fromString('', 500));
      await expectLater(
        session.authorized((_) => site.createDio().get<String>('https://x.it')),
        throwsA(isA<DioException>()),
      );
      expect(session.isLogged, isTrue);
    });
  });

  group('MyAnimeList', () {
    final browser = _FakeBrowser(
      (uri) => 'miruanime://oauth?code=c&state=${uri.queryParameters['state']}',
    );
    late List<Map<String, String>> requests;
    late http.Response Function() refreshAnswer;

    MyAnimeListSession createSession({int expiresIn = 1000}) =>
        MyAnimeListSession(
          storage: storage,
          webAuth: browser,
          httpClient: MockClient((request) async {
            expect(request.headers, isNot(contains('Authorization')));
            requests.add(request.bodyFields);
            return request.bodyFields['grant_type'] == 'refresh_token'
                ? refreshAnswer()
                : _token('first', expiresIn: expiresIn);
          }),
        );

    setUp(() {
      browser.opened.clear();
      requests = [];
      refreshAnswer = () => _token('second');
    });

    test('logs in with PKCE and without a secret', () async {
      final session = createSession();
      await session.logIn();

      final query = browser.opened.single.queryParameters;
      expect(query['client_id'], '22');
      expect(query['redirect_uri'], AccountSession.redirectUri);
      expect(query['code_challenge_method'], 'plain');
      expect(query['code_challenge'], hasLength(64));
      expect(requests.single, {
        'grant_type': 'authorization_code',
        'code': 'c',
        'client_id': '22',
        'redirect_uri': 'miruanime://oauth',
        'code_verifier': query['code_challenge'],
      });
      expect(session.isLogged, isTrue);
    });

    test('sends the token with the updates', () async {
      MyAnimeList.session = createSession();
      addTearDown(() => MyAnimeList.session = MyAnimeListSession());
      await MyAnimeList.session.logIn();
      final site = FakeHttp((_) => json('{}'));
      await MyAnimeList(dio: site.createDio())
          .updateUserList(id: 5, status: MalStatus.current, progress: 3);
      expect(site.requests.single.headers['Authorization'], 'Bearer first');
    });

    test('refreshes the token without a secret', () async {
      final session = createSession(expiresIn: 1);
      await session.logIn();
      expect(await session.authorized((token) async => token), 'second');
      expect(requests.last, {
        'grant_type': 'refresh_token',
        'refresh_token': 'refresh-first',
        'client_id': '22',
      });
      // The new token is saved.
      expect(await session.authorized((token) async => token), 'second');
      expect(requests, hasLength(2));
    });

    test('asks to log in again when the refresh is refused', () async {
      refreshAnswer = () => http.Response('{"error": "invalid_grant"}', 401);
      final session = createSession(expiresIn: 1);
      await session.logIn();
      await expectLater(
        session.authorized((token) async => token),
        throwsA(isA<AccountException>()),
      );
      expect(session.isLogged, isFalse);
      expect(browser.opened, hasLength(1));
    });

    test('stays logged in when the site is down', () async {
      refreshAnswer = () => http.Response('{"error": "server_error"}', 503);
      final session = createSession(expiresIn: 1);
      await session.logIn();
      await expectLater(
        session.authorized((token) async => token),
        throwsA(isA<AccountException>()),
      );
      expect(session.isLogged, isTrue);
    });

    test('stays logged in when the app restarts', () async {
      await createSession().logIn();
      final restarted = createSession();
      await restarted.load();
      expect(restarted.isLogged, isTrue);
    });

    test('forgets the login when the client ID changes', () async {
      await createSession().logIn();
      useIds('MAL_ID=33');
      final updated = createSession();
      await updated.load();
      expect(updated.isLogged, isFalse);
    });

    test('forgets the token after the logout', () async {
      final session = createSession();
      await session.logIn();
      await session.logOut();
      expect(session.isLogged, isFalse);
      await expectLater(
        session.authorized((token) async => token),
        throwsA(isA<AccountException>()),
      );
    });
  });

  test('without a client ID, no login page is shown', () async {
    for (final env in ['MAL_ID=22', 'ANILIST_ID=', 'ANILIST_ID=ID']) {
      useIds(env);
      final page = _FakeBrowser((_) => '');
      await expectLater(
        AnilistSession(storage: storage, webAuth: page).logIn(),
        throwsA(isA<AccountException>()),
      );
      expect(page.opened, isEmpty);
    }
  });
}

http.Response _token(String token, {int expiresIn = 1000}) => http.Response(
  jsonEncode({
    'token_type': 'Bearer',
    'expires_in': expiresIn,
    'access_token': token,
    'refresh_token': 'refresh-$token',
  }),
  200,
);

/// A browser where the user always accepts.
class _FakeBrowser implements BaseWebAuth {
  final String Function(Uri url) _answer;
  final opened = <Uri>[];
  final callbackSchemes = <String>[];
  _FakeBrowser(this._answer);

  @override
  Future<String> authenticate({
    required String callbackUrlScheme,
    required String url,
    required String redirectUrl,
    Map<String, dynamic>? opts,
  }) async {
    opened.add(Uri.parse(url));
    callbackSchemes.add(callbackUrlScheme);
    return _answer(opened.last);
  }
}

class _MemoryStorage implements BaseStorage {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}
