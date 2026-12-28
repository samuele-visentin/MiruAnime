import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/ani_zip/ani_zip.dart';

import '../support/fake_http.dart';

void main() {
  const ids = MediaIds(anilist: 1, myAnimeList: 2);

  test('prefers the titles in Italian, then in English', () async {
    final http = FakeHttp(
      (_) => json('''{"episodes": {
        "1": {"title": {"en": "Dawn", "it": "L`alba"}, "image": "a.jpg"},
        "2": {"title": {"en": "Dusk", "ja": "夕暮れ"}},
        "3": {"title": {"ja": "夜"}, "image": null},
        "4": {},
        "S1": {"title": {"en": "Special"}}
      }}'''),
    );

    final episodes = await AniZip(dio: http.createDio()).getEpisodes(ids);

    expect(http.urls, ['https://api.ani.zip/mappings?mal_id=2']);
    expect(episodes.keys, [1, 2, 3, 4]);
    expect(episodes.values.map((episode) => episode.title), [
      "L'alba",
      'Dusk',
      null,
      null,
    ]);
    expect(episodes[1]!.image, 'a.jpg');
    expect(episodes[2]!.image, isNull);
  });

  test('uses the ID of AniList if it is the only one', () async {
    final http = FakeHttp((_) => json('{"episodes": {}}'));

    await AniZip(dio: http.createDio()).getEpisodes(const MediaIds(anilist: 1));

    expect(http.urls, ['https://api.ani.zip/mappings?anilist_id=1']);
  });

  test('is empty for an anime that the site does not know', () async {
    final http = FakeHttp((_) => json('"Not Found"', status: 404));

    expect(await AniZip(dio: http.createDio()).getEpisodes(ids), isEmpty);
    expect(await AniZip().getEpisodes(const MediaIds()), isEmpty);
  });

  test('a title that is only a number is left out', () {
    for (final text in ['Episode 3', 'episodio 12', 'TBA', 'Untitled', ' ']) {
      expect(EpisodeInfo.cleanTitle(text), isNull, reason: text);
    }
    expect(EpisodeInfo.cleanTitle('Episode of Bardock'), isNotNull);
  });
}
