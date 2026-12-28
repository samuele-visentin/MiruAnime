import 'dart:convert';
import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';

/// Thrown when AnimeWorld answers with something the app can't understand.
class AnimeWorldException implements Exception {
  final String message;

  const AnimeWorldException(this.message);

  @override
  String toString() => message;
}

/// Talks to AnimeWorld, keeping the cookies that the site asks for.
class AnimeWorldClient {
  static var shared = AnimeWorldClient();
  static const _maxRedirects = 5;

  /// Longest page that can be just a script that sets a cookie and reloads.
  static const _maxCookiePageLength = 1000;
  static final _scriptCookie = RegExp(
    r'''document\.cookie\s*=\s*["'`]\s*([^=\s"'`]+)\s*=\s*([^;\s"'`]+)''',
  );
  static final _scriptLocation = RegExp(
    r'''location(?:\.href)?\s*(?:=|\.replace\(|\.assign\()\s*["'`]([^"'`]+)''',
  );

  final Dio _dio;
  final CookieJar _cookies;

  AnimeWorldClient({Dio? dio, CookieJar? cookies})
    : _dio = dio ?? createDio(),
      _cookies = cookies ?? CookieJar() {
    _dio.options
      ..headers[HttpHeaders.userAgentHeader] = userAgent
      ..validateStatus = (status) =>
          status != null && status >= 200 && status < 400;
  }

  /// Downloads a page, following the redirects of the site.
  Future<Response<String>> getPage(
    String url, {
    Map<String, String>? headers,
  }) => _send('GET', url, headers);

  /// The address that [url] redirects to, without loading it.
  Future<String> getRedirect(String url) async {
    final start = AnimeWorldEndPoints.currentUri(url);
    var uri = start;
    for (var i = 0; i <= _maxRedirects; i++) {
      final response = await _load('GET', uri);
      final next = await _nextUri(uri, response);
      if (next == null) break;
      if (next.path != start.path) return next.toString();
      // The page reloads itself after setting a cookie.
      uri = next;
    }
    throw const AnimeWorldException('Reindirizzamento non trovato');
  }

  Future<Map<String, dynamic>> getJson(
    String url, {
    Map<String, String>? headers,
  }) async => _decode(await _send('GET', url, headers));

  /// Like [post], for the addresses that answer with JSON.
  Future<Map<String, dynamic>> postJson(
    String url, {
    Map<String, String>? headers,
  }) async => _decode(await _send('POST', url, headers));

  Future<String>? _csrfToken;

  /// The token that the site wants in the requests that aren't for a page.
  Future<String> csrfToken() =>
      _csrfToken ??= _loadCsrfToken().onError((Object error, stackTrace) {
        _csrfToken = null;
        Error.throwWithStackTrace(error, stackTrace);
      });

  /// Asks the site for another token, if the last one is no longer good.
  void forgetCsrfToken() => _csrfToken = null;

  static final _csrfMeta = RegExp(
    r'''<meta[^>]*csrf-token["'][^>]*content=["']([^"']+)''',
  );

  Future<String> _loadCsrfToken() async {
    final page = await getPage(AnimeWorldEndPoints.sitePrefixS);
    final token = _csrfMeta.firstMatch(page.data ?? '')?[1];
    if (token == null) throw const AnimeWorldException('Pagina senza token');
    return token;
  }

  static Map<String, dynamic> _decode(Response<String> response) {
    try {
      final json = jsonDecode(response.data ?? '');
      if (json is Map) return Map<String, dynamic>.from(json);
    } on FormatException {
      // It is a page: the site is having problems, or has changed.
    }
    throw const AnimeWorldException('Risposta del sito non valida');
  }

  Future<String> post(String url, {Map<String, String>? headers}) async =>
      (await _send('POST', url, headers)).data ?? '';

  /// Sends a request, following the redirects of the site.
  ///
  /// Redirects are followed here, and not by the HTTP client, because each step
  /// can set cookies that the next one needs.
  Future<Response<String>> _send(
    String method,
    String url,
    Map<String, String>? headers,
  ) async {
    var uri = AnimeWorldEndPoints.currentUri(url);
    for (var i = 0; i <= _maxRedirects; i++) {
      final response = await _load(method, uri, headers);
      final next = await _nextUri(uri, response);
      if (next == null) return response;
      uri = next;
    }
    throw const AnimeWorldException(
      'Il sito continua a reindirizzare la pagina',
    );
  }

  /// Sends a single request, with the cookies of its site only.
  ///
  /// The interceptor of dio isn't used because it also gives the cookies of a
  /// redirect to the address it goes to, which can be another site.
  Future<Response<String>> _load(
    String method,
    Uri uri, [
    Map<String, String>? headers,
  ]) async {
    final cookies = await _cookies.loadForRequest(uri);
    final response = await _dio.requestUri<String>(
      uri,
      options: Options(
        method: method,
        headers: {
          ...?headers,
          if (cookies.isNotEmpty)
            HttpHeaders.cookieHeader: cookies
                .map((cookie) => '${cookie.name}=${cookie.value}')
                .join('; '),
        },
        followRedirects: false,
        responseType: ResponseType.plain,
      ),
    );
    await _cookies.saveFromResponse(uri, [
      for (final value
          in response.headers[HttpHeaders.setCookieHeader] ?? const <String>[])
        ?_parseCookie(value),
    ]);
    return response;
  }

  /// Returns null if the cookie isn't valid: the page is good even without it.
  static Cookie? _parseCookie(String value) {
    try {
      return Cookie.fromSetCookieValue(value);
    } on FormatException {
      return null;
    } on HttpException {
      return null;
    }
  }

  Future<Uri?> _nextUri(Uri current, Response<String> response) async {
    final location = response.headers.value(HttpHeaders.locationHeader);
    if (response.statusCode! >= 300 && location != null) {
      return current.resolve(location).replace(scheme: 'https');
    }

    // Sometimes the site answers with a dummy page, whose script sets a cookie
    // and loads the real one.
    final body = response.data ?? '';
    if (body.length > _maxCookiePageLength) return null;
    final cookies = [
      for (final match in _scriptCookie.allMatches(body))
        Cookie(match[1]!, match[2]!)..path = '/',
    ];
    if (cookies.isEmpty) return null;
    await _cookies.saveFromResponse(current, cookies);
    // Without an address, the script loads the same page again.
    final address = _scriptLocation.firstMatch(body)?[1];
    return current.resolve(address ?? '').replace(scheme: 'https');
  }
}
