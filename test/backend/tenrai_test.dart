import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/sites/tenrai/tenrai.dart';

import '../support/fake_http.dart';

/// A page with the given [images] by title of the episode, the newest first as
/// on the site.
String page(Map<String, String> images, {int pages = 1}) => jsonEncode({
  'pagination': {'last_visible_page': pages, 'has_next_page': false},
  'data': [
    for (final MapEntry(key: title, value: image) in images.entries)
      {
        'episode': title,
        'images': {
          'jpg': {'image_url': image},
        },
      },
  ],
});

void main() {
  const link = 'https://myanimelist.net/anime/21';

  Future<Map<int, String>> parse(Map<String, String> images) =>
      Tenrai(dio: FakeHttp((_) => json(page(images))).createDio())
          .getEpisodeImages(link);

  test('finds the images in their full size', () async {
    expect(await parse({'Episode 2': 'b_large.jpg', 'Episode 1': 'a.jpg'}), {
      1: 'a.jpg',
      2: 'b_full.jpg',
    });
  });

  test('leaves out the icons shown instead of an image', () async {
    expect(
      await parse({
        'Episode 2': 'https://cdn.myanimelist.net/images/icon-banned.png',
        'Episode 1': 'a.jpg',
      }),
      {1: 'a.jpg'},
    );
  });

  test('is empty if some episodes are missing', () async {
    expect(await parse({'Episode 3': 'c', 'Episode 1': 'a'}), isEmpty);
  });

  test('is empty if a number is not clear', () async {
    expect(await parse({'Episode 1.5': 'b', 'Episode 1': 'a'}), isEmpty);
  });

  test('is empty without a link or episodes', () async {
    expect(await Tenrai().getEpisodeImages(null), isEmpty);
    expect(await parse({}), isEmpty);
  });

  test('reads all the pages', () async {
    final http = FakeHttp((request) {
      final number = 3 - int.parse(request.uri.queryParameters['page']!);
      return json(page({'Episode $number': '$number'}, pages: 2));
    });

    expect(await Tenrai(dio: http.createDio()).getEpisodeImages(link), {
      1: '1',
      2: '2',
    });
    expect(http.requests.first.uri.path, '/v1/anime/21/videos/episodes');
  });

  test('skips the longest series after one request', () async {
    final http = FakeHttp((_) => json(page({'Episode 1': 'a'}, pages: 28)));

    expect(await Tenrai(dio: http.createDio()).getEpisodeImages(link), isEmpty);
    expect(http.requests, hasLength(1));
  });
}
