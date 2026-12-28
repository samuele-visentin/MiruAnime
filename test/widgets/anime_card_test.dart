import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/anime_row.dart';

import '../support/app.dart';

void main() {
  const long = 'Un titolo molto lungo che occupa per forza diverse righe';

  Anime anime(String title, String episode) =>
      Anime(thumbnail: '', title: title, link: '', info: episode);

  final list = [anime(long, '3'), anime('Corto', '1012'), anime('Altro', '-')];

  Future<void> show(WidgetTester tester, Widget child) {
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    tester.useScreen(phone);
    return tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(body: child),
      ),
    );
  }

  for (final (name, widget) in [
    (
      'row',
      AnimeRow(
        title: 'Lista',
        anime: list,
        episodeOf: (anime) => episodeLabel(anime.info),
      ),
    ),
    (
      'grid',
      AnimeGrid(anime: list, episodeOf: (anime) => episodeLabel(anime.info)),
    ),
  ]) {
    testWidgets('in a $name, titles and episodes are aligned', (tester) async {
      await show(tester, widget);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;

      expect(top('Corto'), top(long));
      expect(top('Altro'), top(long));
      expect(top('Episodio 1012'), top('Episodio 3'));
      expect(top('Da iniziare'), top('Episodio 3'));
      expect(top('Corto'), greaterThan(top('Episodio 1012')));
    });
  }

  testWidgets('a long title is centered in at most three lines', (
    tester,
  ) async {
    await show(tester, AnimeGrid(anime: [anime('$long, $long', '1')]));
    final title = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text('$long, $long'),
        matching: find.byType(RichText),
      ),
    );

    expect(title.maxLines, 3);
    expect(title.didExceedMaxLines, isTrue);
    expect(title.textAlign, TextAlign.center);
  });

  for (final (width, visible) in [
    (360.0, 2),
    (390.0, 2),
    (412.0, 2),
    (430.0, 3),
  ]) {
    testWidgets('a phone $width wide shows $visible posters and a part of the '
        'next one', (tester) async {
      await show(
        tester,
        AnimeRow(
          title: 'Lista',
          anime: [for (var i = 0; i < 9; i++) anime('Anime $i', '1')],
        ),
      );
      tester.useScreen(Size(width, 844));
      await tester.pump();
      final posters = [
        for (var i = 0; i < 9; i++)
          tester.getRect(find.byType(AnimeCard).at(i)),
      ];

      expect(posters.where((poster) => poster.right <= width).length, visible);
      expect(posters[visible].left, lessThan(width));
    });
  }

  testWidgets('an empty row is hidden', (tester) async {
    await show(tester, const AnimeRow(title: 'Vuota', anime: []));

    expect(find.text('Vuota'), findsNothing);
  });

  test('the columns depend on the width', () {
    expect(AnimeGrid.columnsFor(350, FormFactor.phone), 3);
    expect(AnimeGrid.columnsFor(1012, FormFactor.tablet), 6);
    expect(AnimeGrid.columnsFor(150, FormFactor.phone), 2);
  });

  testWidgets('the position in a ranking fills the corner of the poster', (
    tester,
  ) async {
    await show(tester, AnimeCard(anime: list[1], width: 150, rank: '10'));
    final poster = tester.getRect(find.byType(CoverImage).first);
    final rank = tester.getRect(
      find
          .ancestor(of: find.text('10'), matching: find.byType(Container))
          .first,
    );
    expect(rank.bottomLeft, poster.bottomLeft);
  });
}
