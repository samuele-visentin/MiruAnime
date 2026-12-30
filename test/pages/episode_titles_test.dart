import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/skeleton.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/site_pages.dart';

class _SlowCatalogue extends EpisodeCatalogue {
  final Future<Map<int, EpisodeInfo>> answer;
  _SlowCatalogue(this.answer);

  @override
  Stream<Map<int, EpisodeInfo>> load(MediaIds ids, {required int last}) =>
      Stream.fromFuture(answer);
}

void main() {
  const long =
      'Un titolo molto lungo, che racconta quasi tutto quello che succede '
      "nell'episodio e che non può stare in due righe di nessuno schermo";

  Future<void> show(
    WidgetTester tester,
    Size size, {
    Map<int, EpisodeInfo> episodes = const {
      1: EpisodeInfo(title: long),
      2: EpisodeInfo(title: 'Breve'),
      3: EpisodeInfo(),
    },
    double textScale = 1,
    bool loadingImages = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.useScreen(size);
    final details = (await tester.runAsync(() async {
      final details = await openDetails(
        body: animePage(otherServer: false, episodes: ['1', '2', '3']),
        episodes: episodes,
        images: FakeImages(loading: loadingImages),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      return details;
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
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
  }

  Finder episode(int number) => find.textContaining('Episodio $number');

  for (final (name, size) in [('phone', phone), ('tablet', tablet)]) {
    testWidgets('on a $name the title is under the number', (tester) async {
      await show(tester, size);
      await tester.scrollUntilVisible(
        episode(3),
        200,
        scrollable: find.byType(Scrollable).last,
      );

      expect(
        tester.getTopLeft(find.text('Breve')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(episode(2)).dy - 1),
      );
      expect(episode(3), findsOneWidget);
    });
  }

  for (final (width, expected) in [
    (320.0, 280 / 3),
    (390.0, 350 / 3),
    (430.0, 124.0),
    (tablet.width, 92.0),
  ]) {
    testWidgets('the images fit in a screen $width wide', (tester) async {
      await show(
        tester,
        Size(width, 900),
        loadingImages: true,
        episodes: {
          for (var i = 1; i <= 3; i++)
            i: EpisodeInfo(title: long, image: 'https://image/$width-$i.jpg'),
        },
      );
      await tester.scrollUntilVisible(
        episode(3),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final image = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CoverImage &&
              widget.url == 'https://image/$width-3.jpg',
        ),
      );

      expect(image.width, moreOrLessEquals(expected, epsilon: 0.1));
      expect(image.width / image.height, moreOrLessEquals(16 / 9));
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [phone, tablet, television]) {
    testWidgets(
      'the episodes wait for their images, and do not move, on $size',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.useScreen(size);
        final answer = Completer<Map<int, EpisodeInfo>>();
        addTearDown(() => answer.isCompleted ? null : answer.complete({}));
        final details = (await tester.runAsync(
          () => openDetails(
            body: animePage(otherServer: false, episodes: ['1', '2', '3']),
            catalogue: _SlowCatalogue(answer.future),
          ),
        ))!;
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
        final list = find.byType(CustomScrollView).last;
        await tester.drag(list, const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 100));
        expect(details.isPreparing, isTrue);
        expect(find.byType(Skeleton), findsWidgets);
        expect(find.textContaining('Episodio'), findsNothing);

        // They don't wait forever.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1600)),
        );
        await tester.pumpAndSettle();
        expect(details.isPreparing, isFalse);
        expect(find.byType(Skeleton), findsNothing);
        Rect place(String number) => tester.getRect(
          find
              .ancestor(
                of: find.textContaining(number, findRichText: true).last,
                matching: find.byType(Pressable),
              )
              .first,
        );
        final before = [
          for (final number in ['1', '2', '3']) place(number),
        ];

        // The images that arrive later take the space that was left for them.
        await tester.runAsync(() async {
          answer.complete({
            for (var i = 1; i <= 3; i++)
              i: EpisodeInfo(
                title: 'Titolo $i',
                image: 'https://image/tardi$i',
              ),
          });
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(find.text('Titolo 2'), findsOneWidget);
        expect([
          for (final number in ['1', '2', '3']) place(number),
        ], before);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('on a television the titles have more space', (tester) async {
    await show(tester, television);
    double width(int number) =>
        tester.getTopLeft(episode(number + 1)).dx -
        tester.getTopLeft(episode(number)).dx;

    expect(find.text('Breve'), findsOneWidget);
    expect(width(1), greaterThan(television.width / 6));
    // Without a title, there is the big number.
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('without titles a television shows only the numbers', (
    tester,
  ) async {
    await show(tester, television, episodes: {});

    expect(find.text('Episodio'), findsNWidgets(3));
  });

  testWidgets('a bigger text still fits', (tester) async {
    await show(tester, phone, textScale: 1.6);
    await tester.scrollUntilVisible(
      episode(3),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('holding an episode shows the whole title', (tester) async {
    await show(tester, television);
    await tester.longPress(find.text(long));
    await tester.pumpAndSettle();

    expect(find.text('Guarda'), findsOneWidget);
    final title = tester.widget<Text>(find.text(long).last);
    expect(title.maxLines, isNull);
  });
}
