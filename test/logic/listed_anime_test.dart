import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/listed_anime.dart';

import '../support/fake_lists.dart';

void main() {
  AnimeDatabase saved(
    String id, {
    String episode = '-',
    bool isFinished = false,
  }) => AnimeDatabase(
    animeID: id,
    title: 'Saved $id',
    imgUrl: '',
    animeUrl: '/play/$id',
    currentEpisode: episode,
    time: '2026-01-02',
    animeIsFinished: false,
    userFinishedToWatch: isFinished,
  );

  const local = AnimeSource.local;
  const anilist = AnimeSource.anilist;
  const mal = AnimeSource.myAnimeList;

  test('an anime in all the lists is shown once', () {
    final merged = mergeLists(
      [saved('a', episode: '2')],
      {
        anilist: [tracked('A', anilist: 1, mal: 10, watched: 4)],
        mal: [tracked('A', mal: 10, watched: 3)],
      },
      const {'a': MediaIds(anilist: 1, myAnimeList: 10)},
    );

    expect(merged.single.sources, {local, anilist, mal});
    expect(merged.single.title, 'Saved a');
    expect(merged.single.label, 'Episodio 4');
    expect(merged.single.isOnlyOnline, isFalse);
  });

  test('the same anime on the two sites is shown once', () {
    final merged = mergeLists(const [], {
      anilist: [tracked('A', anilist: 1, mal: 10), tracked('C', anilist: 3)],
      mal: [tracked('A', mal: 10), tracked('B', mal: 3)],
    }, const {});

    expect(merged.map((anime) => anime.sources), [
      {anilist, mal},
      // The IDs of a site mean nothing on the other.
      {anilist},
      {mal},
    ]);
    expect(merged.every((anime) => anime.isOnlyOnline), isTrue);
    expect(merged.first.ids.anilist, 1);
    expect(merged.first.ids.myAnimeList, 10);
  });

  test('the subbed and the dubbed versions stay apart', () {
    const ids = MediaIds(myAnimeList: 10);
    final merged = mergeLists(
      [saved('sub', episode: '5'), saved('dub')],
      {
        mal: [tracked('A', mal: 10, watched: 1)],
      },
      const {'sub': ids, 'dub': ids},
    );

    expect(merged.map((anime) => anime.sources), [
      {local, mal},
      {local, mal},
    ]);
    // The episode on the device comes after.
    expect(merged.first.label, 'Episodio 5');
  });

  test('without IDs nothing is put together', () {
    final merged = mergeLists(
      [saved('a'), saved('b')],
      {
        mal: [tracked('A', mal: 10)],
      },
      const {'a': MediaIds()},
    );

    expect(merged, hasLength(3));
  });

  test('knows what is finished', () {
    ListedAnime online(TrackingStatus status) => mergeLists(const [], {
      mal: [tracked('A', mal: 1, status: status, watched: 2)],
    }, const {}).single;

    expect(online(TrackingStatus.current).isFinished, isFalse);
    expect(online(TrackingStatus.planning).isFinished, isFalse);
    expect(online(TrackingStatus.paused).isFinished, isFalse);
    expect(online(TrackingStatus.completed).isFinished, isTrue);
    expect(online(TrackingStatus.dropped).isFinished, isTrue);
    expect(online(TrackingStatus.dropped).label, 'Abbandonato');
    expect(
      mergeLists(
        [saved('a', isFinished: true)],
        const {},
        const {},
      ).single.isFinished,
      isTrue,
    );
  });
}
