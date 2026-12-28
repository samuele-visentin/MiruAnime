import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/anime_page/episode_groups.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/fake_lists.dart';
import '../support/site_pages.dart';

void main() {
  Future<AnimeDetails> show(
    WidgetTester tester,
    Size size, {
    int episodes = 1155,
    int watched = 0,
  }) async {
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    tester.useScreen(size);
    final lists = OnlineLists(
      sites: [
        FakeSite(AnimeSource.myAnimeList, [
          tracked('A', mal: 21, watched: watched),
        ]).site,
      ],
    );
    final details = (await tester.runAsync(() async {
      final details = await openDetails(
        body: animePage(
          otherServer: false,
          episodes: [for (var i = 1; i <= episodes; i++) '$i'],
        ),
        lists: lists,
      );
      await lists.refresh();
      return details;
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: details,
            builder: (_, _) =>
                AnimeContent(details: details, anime: details.anime!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return details;
  }

  Finder episode(int number, Size size) =>
      find.text(size == television ? '$number' : 'Episodio $number');

  /// What scrolls the episodes.
  Finder pageOf(WidgetTester tester) => find
      .ancestor(
        of: find.byType(SliverEpisodeGroups, skipOffstage: false),
        matching: find.byType(Scrollable),
      )
      .first;

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('television', television),
  ]) {
    group('on a $name', () {
      testWidgets('starts from the group of the next episode', (tester) async {
        await show(tester, size, watched: 700);

        expect(find.text('701–750'), findsOneWidget);
        await tester.scrollUntilVisible(
          episode(701, size),
          100,
          scrollable: pageOf(tester),
        );
        expect(episode(1, size), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('shows the group that is chosen', (tester) async {
        final details = await show(tester, size);
        final page = pageOf(tester);
        await tester.scrollUntilVisible(
          find.text('51–100'),
          100,
          scrollable: page,
        );
        // Away from the bar at the top.
        await tester.drag(page, const Offset(0, 150));
        await tester.pumpAndSettle();
        await tester.tap(find.text('51–100'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          episode(51, size),
          100,
          scrollable: page,
        );
        expect(episode(1, size), findsNothing);

        // It follows the user when they go on.
        details.markWatched(details.episodes[299]);
        details.saveProgress(
          details.episodes[299],
          const Duration(minutes: 24),
          const Duration(minutes: 24),
        );
        await tester.pumpAndSettle();
        tester.state<ScrollableState>(page).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('301–350'),
          100,
          scrollable: page,
        );
        expect(find.text('1–50'), findsNothing);
      });

      testWidgets('few episodes are not divided', (tester) async {
        await show(tester, size, episodes: 50);
        expect(find.text('1–50'), findsNothing);
      });
    });
  }

  testWidgets('a remote control goes through the groups', (tester) async {
    await show(tester, television);
    bool isOnGroup() {
      final context = FocusManager.instance.primaryFocus!.context!;
      return find
          .descendant(
            of: find.byElementPredicate((element) => element == context),
            matching: find.textContaining('–'),
          )
          .evaluate()
          .isNotEmpty;
    }

    for (var i = 0; i < 8 && !isOnGroup(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }
    expect(isOnGroup(), isTrue);
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
