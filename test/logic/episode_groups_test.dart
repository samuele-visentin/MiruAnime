import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/logic/episode_groups.dart';

void main() {
  List<EpisodeGroup> group(Iterable<Object> titles, {int size = 50}) =>
      groupEpisodes([
        for (final title in titles)
          AnimeWorldEpisode(
            title: '$title',
            commentID: '',
            dataID: '',
            isFinal: false,
            referer: '',
          ),
      ], size: size);
  List<String> labels(List<EpisodeGroup> groups) => [
    for (final group in groups) group.label,
  ];
  Iterable<int> range(int first, int last) =>
      Iterable.generate(last - first + 1, (i) => first + i);

  test('an anime with few episodes is not divided', () {
    expect(group([]), isEmpty);
    expect(group(range(1, 50)), hasLength(1));
  });

  test('divides the others by fifty', () {
    final groups = group(range(1, 120));
    expect(labels(groups), ['1–50', '51–100', '101–120']);
    expect(groups.map((group) => group.episodes.length), [50, 50, 20]);
  });

  test('every episode is in a group, in the same order', () {
    final titles = [...range(1, 1155).map((e) => '$e')];
    final all = group(titles).expand((group) => group.episodes);
    expect(all.map((episode) => episode.title), titles);
  });

  test('missing and decimal numbers do not move the others', () {
    final groups = group([
      0,
      ...range(1, 30),
      '30.5',
      ...range(33, 50),
      '50.5',
      '51-52',
      ...range(53, 110),
    ]);
    expect(labels(groups), ['0–50.5', '51–100', '101–110']);
  });

  test('an episode without a number stays with the one before', () {
    final groups = group(['Speciale', 1, 2, 'Extra', 3, 4, 'Fine'], size: 2);
    expect(groups.map((group) => group.episodes.length), [4, 3]);
  });

  test('can start from any number', () {
    expect(labels(group(range(501, 560))), ['501–550', '551–560']);
    expect(labels(group([...range(1, 50), 51])).last, '51');
  });
}
