import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/parser.dart';
import 'package:miru_anime/pages/home_page/featured_anime.dart';
import 'package:miru_anime/pages/home_page/home_content.dart';
import 'package:miru_anime/pages/home_page/recommended_anime.dart';
import 'package:miru_anime/pages/home_page/tv_home_content.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';

import '../support/app.dart';
import '../support/site_pages.dart';

void main() {
  for (final (name, size) in [('phone', phone), ('tablet', tablet)]) {
    testWidgets('on a $name the first of the chosen ranking is at the top', (
      tester,
    ) async {
      CachedNetworkImageProvider.defaultCacheManager = FakeImages();
      tester.useScreen(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: themeAppPurple,
          home: Scaffold(
            body: HomeContent(
              page: parseHomePage(homePage()),
              ongoing: const [],
            ),
          ),
        ),
      );

      for (final (tab, id, label) in [
        ('Oggi', 'day', 'Primo nella top di oggi'),
        ('Settimana', 'week', 'Primo nella top della settimana'),
        ('Mese', 'month', 'Primo nella top del mese'),
      ]) {
        await tester.tap(slidingTab(tab));
        await tester.pumpAndSettle();
        Finder inside(Type type, String text) =>
            find.descendant(of: find.byType(type), matching: find.text(text));

        expect(inside(FeaturedAnime, label), findsOneWidget);
        expect(inside(FeaturedAnime, '$id-1'), findsOneWidget);
        // The list goes on from the second.
        expect(inside(AnimeCard, '$id-1'), findsNothing);
        expect(inside(AnimeCard, '$id-2'), findsOneWidget);
        expect(inside(AnimeCard, '1'), findsNothing);
        expect(inside(AnimeCard, '2'), findsOneWidget);
      }
    });
  }

  Future<void> show(WidgetTester tester, Size size, Widget child) {
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    tester.useScreen(size);
    return tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(body: child),
      ),
    );
  }

  group('the recommended anime are wide banners', () {
    Anime anime(String title) => Anime(
      title: title,
      link: '',
      thumbnail: '',
      description: 'La trama di $title',
    );
    double widthOf(WidgetTester tester, String title) => tester
        .getSize(
          find
              .ancestor(of: find.text(title), matching: find.byType(SizedBox))
              .first,
        )
        .width;

    testWidgets('as large as the page if there is only one', (tester) async {
      await show(tester, phone, RecommendedAnime([anime('Uno')]));

      expect(widthOf(tester, 'Uno'), phone.width - 40);
      expect(find.text('La trama di Uno'), findsOneWidget);
    });

    testWidgets('and the next one can be seen', (tester) async {
      await show(tester, phone, RecommendedAnime([anime('Uno'), anime('Due')]));

      expect(widthOf(tester, 'Uno'), lessThan(phone.width - 40));
      expect(
        tester.getTopLeft(find.byType(CoverImage).last).dx,
        lessThan(phone.width),
      );
    });

    testWidgets('and all can be reached with a finger', (tester) async {
      await show(
        tester,
        phone,
        RecommendedAnime([for (var i = 0; i < 8; i++) anime('Anime $i')]),
      );
      expect(find.text('Anime 7').hitTestable(), findsNothing);
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(HorizontalStrip), const Offset(-360, 0));
        await tester.pumpAndSettle();
      }

      expect(find.text('Anime 7').hitTestable(), findsOneWidget);
    });

    testWidgets('hidden if there are none', (tester) async {
      await show(tester, phone, const RecommendedAnime([]));

      expect(find.text(RecommendedAnime.title), findsNothing);
    });
  });

  testWidgets('on television the remote control reaches the banners', (
    tester,
  ) async {
    await show(
      tester,
      television,
      TvHomeContent(page: parseHomePage(homePage()), ongoing: const []),
    );
    await tester.pumpAndSettle();
    // The three rankings come first.
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }

    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      focused.findAncestorWidgetOfExactType<RecommendedAnime>(),
      isNotNull,
    );
    // In the banner, and at the top of the page.
    expect(find.text('slide'), findsNWidgets(2));
  });

  testWidgets('on television a new row leaves the focus where it is', (
    tester,
  ) async {
    final page = parseHomePage(homePage());
    await show(
      tester,
      television,
      TvHomeContent(page: page, ongoing: const []),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    String focusedTitle() => tester
        .widget<AnimeCard>(
          find.ancestor(
            of: find.byKey(const ValueKey('focusRing')),
            matching: find.byType(AnimeCard),
          ),
        )
        .anime
        .title;
    final title = focusedTitle();

    await show(
      tester,
      television,
      TvHomeContent(
        page: page,
        ongoing: [Anime(title: 'In corso', link: '', thumbnail: '')],
      ),
    );
    await tester.pumpAndSettle();

    expect(focusedTitle(), title);
  });
}
