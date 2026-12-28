import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_details.dart';
import '../support/fake_lists.dart';

void main() {
  const duration = Duration(minutes: 24);
  const half = Duration(minutes: 12);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// The page of the test is of the anime 21, on both sites.
  Future<AnimeDetails> open({int? anilist, int? mal}) async {
    final lists = OnlineLists(
      sites: [
        FakeSite(AnimeSource.anilist, [
          if (anilist != null) tracked('A', anilist: 21, watched: anilist),
        ]).site,
        FakeSite(AnimeSource.myAnimeList, [
          tracked('Another', mal: 5, watched: 12),
          if (mal != null) tracked('A', mal: 21, watched: mal),
        ]).site,
      ],
    );
    final details = await openDetails(lists: lists);
    await lists.refresh();
    return details;
  }

  test('starts after the last episode watched online', () async {
    final details = await open(anilist: 1);

    expect(details.lastWatched, details.episodes.first);
    expect(details.nextToWatch, details.episodes[1]);
    expect(details.isResuming, isFalse);
  });

  test('uses the site that is further', () async {
    final details = await open(anilist: 0, mal: 1);

    expect(details.nextToWatch, details.episodes[1]);
  });

  test('ignores the other anime, and those not started', () async {
    expect((await open()).nextToWatch!.title, '1');
    expect((await open(anilist: 0, mal: 0)).nextToWatch!.title, '1');
  });

  test('an episode left halfway here is still resumed', () async {
    // The app sends the episode as soon as it is opened.
    final details = await open(anilist: 1);
    details.markWatched(details.episodes.first);
    details.saveProgress(details.episodes.first, half, duration);

    expect(details.nextToWatch, details.episodes.first);
    expect(details.isResuming, isTrue);
    expect(details.positionOf(details.episodes.first), half);
  });

  test('an episode that comes after the online ones is resumed', () async {
    final details = await open(mal: 1);
    details.saveProgress(details.episodes[1], half, duration);

    expect(details.nextToWatch, details.episodes[1]);
    expect(details.isResuming, isTrue);
  });

  test('watching an old episode again starts from there', () async {
    final details = await open(mal: 12);
    details.markWatched(details.episodes.first);

    expect(details.nextToWatch, details.episodes.first);
  });

  test('stays on the last episode if the anime is finished', () async {
    final details = await open(mal: 500);

    expect(details.nextToWatch, details.episodes.last);
    expect(details.isResuming, isFalse);
  });
}
