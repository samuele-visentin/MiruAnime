import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/sites/tenrai/tenrai.dart';

import '../support/fake_http.dart';

void main() {
  test('reads the titles and the images in their full size', () async {
    final http = FakeHttp(
      (_) => json('''{"data": [
        {"mal_id": 101, "title": "Alba", "images": {"jpg": {
          "image_url": "https://img/a_large.jpg"}}},
        {"mal_id": 102, "title": "Episode 102", "images": {"jpg": {
          "image_url": "https://cdn.myanimelist.net/images/icon-banned.png"}}},
        {"mal_id": 103, "title": null}
      ]}'''),
    );

    final episodes = await Tenrai(dio: http.createDio())
        .getEpisodes(21, page: 2);

    expect(http.urls, ['https://api.tenrai.org/v1/anime/21/episodes?page=2']);
    expect(episodes.keys, [101, 102, 103]);
    expect(episodes[101]!.title, 'Alba');
    expect(episodes[101]!.image, 'https://img/a_full.jpg');
    for (final number in [102, 103]) {
      expect(episodes[number]!.title, isNull);
      expect(episodes[number]!.image, isNull);
    }
  });

  test('knows the page of an episode', () {
    expect([1, 100, 101, 1155].map(Tenrai.pageOf), [1, 1, 2, 12]);
  });
}
