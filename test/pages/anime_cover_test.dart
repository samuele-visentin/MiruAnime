import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/pages/anime_page/anime_header.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_details.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const cover = 'https://list.site/cover.jpg';

  TrackedAnime online(String image) => TrackedAnime(
    ids: const MediaIds(anilist: 1),
    titles: const ['Titolo'],
    image: image,
    status: TrackingStatus.current,
    watched: 0,
    updated: DateTime(2026),
  );

  /// A page of the fake site, opened from the list with [cover].
  Future<AnimeDetails> open(String? cover) async {
    // Prepares the fake site too.
    await openDetails();
    final details = AnimeDetails(
      url: 'https://www.animeworld.ac/play/titolo.id',
      cover: cover,
      library: EmptyLibrary(),
      sync: NoSync(),
      lists: OnlineLists(sites: []),
    );
    addTearDown(details.dispose);
    await details.load();
    return details;
  }

  test('an online anime has the poster of its list', () {
    ListedAnime listed(List<String> images) => mergeLists(const [], {
      for (final (index, image) in images.indexed)
        [AnimeSource.anilist, AnimeSource.myAnimeList][index]: [online(image)],
    }, const {}).single;

    expect(listed([cover, 'https://other.site/x.jpg']).cover, cover);
    expect(listed(['', cover]).cover, cover);
    expect(listed(['']).cover, isNull);
  });

  test('without a poster of the list, or if it fails, there is that of the '
      'site', () async {
    final site = await open(null);
    expect(site.cover, site.anime!.image);

    final details = await open(cover);
    expect(details.cover, cover);
    details.onCoverFailed();
    expect(details.cover, details.anime!.image);
  });

  for (final size in [phone, tablet, television]) {
    testWidgets('the page shows the poster of the list on $size', (
      tester,
    ) async {
      tester.useScreen(size);
      final details = (await tester.runAsync(() => open(cover)))!;
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CurrentTab(),
          child: MaterialApp(
            theme: themeAppPurple,
            home: Scaffold(
              body: AnimeContent(details: details, anime: details.anime!),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.widget<AnimePoster>(find.byType(AnimePoster)).url, cover);
    });
  }
}
