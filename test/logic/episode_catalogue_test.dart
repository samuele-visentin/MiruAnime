import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';

import '../support/app.dart';
import '../support/fake_http.dart';

/// The answer of Tenrai with the given titles.
String tenrai(Map<int, String> titles) => jsonEncode({
  'data': [
    for (final MapEntry(key: number, value: title) in titles.entries)
      {'mal_id': number, 'title': title},
  ],
});

void main() {
  const ids = MediaIds(anilist: 1, myAnimeList: 2);
  late EpisodeCatalogue catalogue;
  setUp(() => catalogue = EpisodeCatalogue());

  FakeHttp answer({
    Map<int, EpisodeInfo> aniZip = const {},
    Map<int, String> Function(int page)? myAnimeList,
  }) {
    final http = FakeHttp((RequestOptions request) {
      if (request.uri.host == 'api.ani.zip') {
        return json(aniZipEpisodes(aniZip));
      }
      final page = int.parse(request.uri.queryParameters['page']!);
      return json(tenrai(myAnimeList?.call(page) ?? {}));
    });
    sharedDio.httpClientAdapter = http;
    return http;
  }

  Future<Map<int, String?>> titles(int last) async => {
    for (final MapEntry(:key, :value)
        in (await catalogue.load(ids, last: last).toList())
                .lastOrNull
                ?.entries ??
            const <MapEntry<int, EpisodeInfo>>[])
      key: value.title,
  };

  const full = EpisodeInfo(title: 'A', image: 'a');

  test('asks only ani.zip, once, if it has everything', () async {
    final http = answer(aniZip: {1: full, 2: full});

    expect(await titles(2), {1: 'A', 2: 'A'});
    expect(await titles(2), {1: 'A', 2: 'A'});
    expect(http.requests, hasLength(1));
  });

  test('takes from MyAnimeList only what is missing', () async {
    final http = answer(
      aniZip: {
        for (var i = 1; i <= 250; i++) i: full,
        150: const EpisodeInfo(image: 'b'),
      },
      myAnimeList: (_) => {149: 'M', 150: 'M'},
    );

    final found = await titles(250);

    expect(found[149], 'A');
    expect(found[150], 'M');
    expect(http.urls.last, endsWith('/episodes?page=2'));
    expect(http.requests, hasLength(2));
  });

  test('uses MyAnimeList if ani.zip does not have the anime', () async {
    answer(myAnimeList: (_) => {1: 'M', 2: 'N'});

    expect(await titles(2), {1: 'M', 2: 'N'});
  });

  test('is empty if the sites divide the seasons in another way', () async {
    answer(
      aniZip: {for (var i = 1; i <= 12; i++) i: full},
      myAnimeList: (_) => {for (var i = 1; i <= 12; i++) i: 'M'},
    );

    expect(await titles(24), isEmpty);
    // The last episodes may just not be there yet.
    expect(await titles(14), hasLength(12));
  });

  test('limits the requests for the longest series', () async {
    final http = answer(
      myAnimeList: (page) => {
        for (var i = 1; i <= 100; i++) (page - 1) * 100 + i: 'M',
      },
    );

    expect(await titles(1155), hasLength(500));
    expect(http.requests, hasLength(1 + 5));
  });

  test('tries again after an error', () async {
    sharedDio.httpClientAdapter = FakeHttp((_) => throw Exception('offline'));
    expect(await titles(1), isEmpty);

    answer(aniZip: {1: full});
    expect(await titles(1), {1: 'A'});
  });
}
