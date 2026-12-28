import 'dart:convert';
import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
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
  static final _cookiePage = RegExp(
    r'document\.cookie\s*=\s*"([^=]+)=([^;\s"]+).*?location\.href\s*=\s*"([^"]+)"',
    dotAll: true,
  );

  final Dio _dio;
  final CookieJar _cookies;

  AnimeWorldClient({Dio? dio, CookieJar? cookies})
    : _dio = dio ?? createDio(),
      _cookies = cookies ?? CookieJar() {
    _dio.interceptors.add(CookieManager(_cookies));
    _dio.options
      ..headers[HttpHeaders.userAgentHeader] = userAgent
      ..validateStatus = (status) =>
          status != null && status >= 200 && status < 400;
  }

  /// Downloads a page, following the redirects of the site.
  ///
  /// Redirects are followed here, and not by the HTTP client, because each step
  /// can set cookies that the next one needs.
  Future<Response<String>> getPage(
    String url, {
    Map<String, String>? headers,
  }) async {
    var uri = AnimeWorldEndPoints.currentUri(url);
    for (var i = 0; i <= _maxRedirects; i++) {
      final response = await _dio.getUri<String>(
        uri,
        options: Options(
          headers: headers,
          followRedirects: false,
          responseType: ResponseType.plain,
        ),
      );
      final next = await _nextUri(uri, response);
      if (next == null) return response;
      uri = next;
    }
    throw const AnimeWorldException(
      'Il sito continua a reindirizzare la pagina',
    );
  }

  /// The address that [url] redirects to, without loading it.
  Future<String> getRedirect(String url) async {
    final start = Uri.parse(url);
    var uri = start;
    for (var i = 0; i <= _maxRedirects; i++) {
      final response = await _dio.getUri<String>(
        uri,
        options: Options(
          followRedirects: false,
          responseType: ResponseType.plain,
        ),
      );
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
  }) async {
    final response = await _dio.get<dynamic>(
      url,
      options: Options(headers: headers),
    );
    final data = response.data;
    final json = data is String ? jsonDecode(data) : data;
    if (json is! Map) {
      throw const AnimeWorldException('Risposta del sito non valida');
    }
    return Map<String, dynamic>.from(json);
  }

  Future<String> post(String url, {Map<String, String>? headers}) async {
    final response = await _dio.post<String>(
      url,
      options: Options(headers: headers, responseType: ResponseType.plain),
    );
    return response.data ?? '';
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
    final match = _cookiePage.firstMatch(body);
    if (match == null) return null;
    final cookie = Cookie(match.group(1)!.trim(), match.group(2)!.trim())
      ..path = '/';
    await _cookies.saveFromResponse(current, [cookie]);
    return current.resolve(match.group(3)!).replace(scheme: 'https');
  }
}
