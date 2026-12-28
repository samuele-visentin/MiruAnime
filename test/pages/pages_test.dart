import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/pages/home_page/featured_anime.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:provider/provider.dart';

import '../support/app.dart';
import '../support/objectbox.dart';

/// Uses the app as the user does, with a fake site.
void main() {
  if (objectBoxMissing != null) {
    test('pages', () {}, skip: objectBoxMissing);
    return;
  }

  setUp(setUpApp);

  /// A main page in the bar at the bottom.
  Finder tab(IconData icon) {
    final label = AppTab.values.firstWhere((tab) => tab.icon == icon).label;
    return find.byWidgetPredicate(
      (widget) => widget is Pressable && widget.semanticLabel == label,
    );
  }

  Future<void> openExplore(WidgetTester tester) =>
      tester.tapAndSettle(tab(Icons.search_rounded));
  void goBack(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator)).pop();

  group('home', () {
    for (final (name, size) in [('phone', phone), ('tablet', tablet)]) {
      testWidgets('has only the random button at the top on a $name', (
        tester,
      ) async {
        tester.view.padding = const FakeViewPadding(top: 94);
        addTearDown(tester.view.reset);
        await tester.openApp(size);

        expect(find.text('MiruAnime'), findsNothing);
        final cover = tester.getRect(find.byType(FeaturedAnime));
        final button = tester.getRect(
          find.ancestor(
            of: find.byIcon(Icons.shuffle_rounded),
            matching: find.byType(AppIconButton),
          ),
        );
        // The image goes under the status bar, and the button doesn't.
        expect(cover.top, 0);
        expect(button.top, greaterThanOrEqualTo(94 / 2));
        expect(button.right, greaterThan(size.width - 40));
      });
    }

    testWidgets('shows its sections', (tester) async {
      await tester.openApp();

      expect(find.text('Primo nella top di oggi'), findsOneWidget);
      expect(find.text('Top anime'), findsOneWidget);
      expect(find.text('Continua a guardare'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Prossime uscite · Inverno 2027'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
    });

    testWidgets('shows another ranking', (tester) async {
      await tester.openApp();
      expect(find.text('day-1'), findsOneWidget);
      await tester.tapAndSettle(slidingTab('Mese'));

      expect(find.text('day-1'), findsNothing);
      expect(find.text('month-1'), findsOneWidget);
    });

    testWidgets('explains an error, that can be retried', (tester) async {
      var offline = true;
      setUpApp(
        (uri) => offline ? throw Exception('offline') : defaultSite(uri),
      );
      await tester.openApp();
      expect(find.byType(DefaultErrorPage), findsOneWidget);

      offline = false;
      await tester.tapAndSettle(find.text('Riprova'));
      expect(find.byType(DefaultErrorPage), findsNothing);
      expect(find.text('Primo nella top di oggi'), findsOneWidget);
    });
  });

  group('explore', () {
    for (final (button, content) in [
      ('Ultimi episodi', 'Primo'),
      ('Nuove aggiunte', 'Secondo'),
      ('In corso', 'Primo'),
      ('Prossime uscite', 'Inverno 2027'),
      ('News', 'Notizia'),
      ('Music', 'Primo'),
      ('Arti Marziali', 'Primo'),
    ]) {
      testWidgets('opens $button', (tester) async {
        await tester.openApp();
        await openExplore(tester);
        await tester.tapAndSettle(find.text(button).last);

        expect(find.text(content), findsWidgets);
      });
    }

    testWidgets('opens a random anime', (tester) async {
      await tester.openApp();
      await openExplore(tester);
      await tester.tapAndSettle(find.text('Casuale'));

      expect(find.text('Titolo'), findsOneWidget);
    });

    testWidgets('searches a title, and goes back when it is cleared', (
      tester,
    ) async {
      await tester.openApp();
      await openExplore(tester);
      await tester.enterText(find.byType(TextField), 'Naruto');
      await tester.settle();
      expect(
        find.descendant(
          of: find.byType(AnimeGrid),
          matching: find.text('Naruto'),
        ),
        findsOneWidget,
      );

      await tester.tapAndSettle(find.byTooltip('Cancella'));
      expect(find.byType(AnimeGrid), findsNothing);
      expect(find.text('Categorie'), findsOneWidget);
    });

    testWidgets('the advanced search remembers and clears the filters', (
      tester,
    ) async {
      await tester.openApp();
      await openExplore(tester);
      await tester.tapAndSettle(find.byIcon(Icons.filter_alt_outlined));
      await tester.tapAndSettle(find.text('Stato'));
      await tester.tapAndSettle(find.text('Finiti'));
      await tester.tapAndSettle(find.text('Chiudi'));
      expect(find.text('Finiti'), findsOneWidget);

      await tester.tapAndSettle(find.text('Azzera'));
      expect(find.text('Finiti'), findsNothing);
      await tester.tapAndSettle(find.text('Cerca'));
      expect(find.text('Primo'), findsOneWidget);
    });
  });

  group('anime', () {
    testWidgets('added to the list is shown in the home', (tester) async {
      await tester.openApp();
      await tester.tapAndSettle(find.text('day-1').last);
      expect(find.text('Titolo'), findsOneWidget);
      expect(find.text('Guarda episodio 1'), findsOneWidget);
      expect(find.text('Episodio 12'), findsOneWidget);

      await tester.tapAndSettle(find.byIcon(Icons.bookmark_border_rounded));
      goBack(tester);
      await tester.settle();
      await tester.drag(find.text('Top anime'), const Offset(0, 1000));
      await tester.settle();
      expect(find.text('Continua a guardare'), findsOneWidget);
      expect(find.text('Da iniziare'), findsOneWidget);

      await tester.tapAndSettle(tab(Icons.bookmark_border_rounded));
      expect(find.text('Titolo'), findsOneWidget);
      await tester.tapAndSettle(slidingTab('Finiti'));
      expect(find.text('Titolo'), findsNothing);
    });

    testWidgets('shows its details and the similar ones', (tester) async {
      await tester.openApp();
      await tester.tapAndSettle(find.text('day-1').last);
      await tester.tapAndSettle(slidingTab('Dettagli'));
      expect(find.text('Una lunga storia'), findsOneWidget);
      expect(find.text('24 min/ep'), findsOneWidget);

      await tester.tapAndSettle(slidingTab('Simili'));
      expect(find.text('simile'), findsOneWidget);
      expect(find.text('correlato'), findsOneWidget);
    });

    for (final loading in [true, false]) {
      testWidgets(
        loading
            ? 'shows the image only of the episodes that have one'
            : 'shows the plain episode if its image is broken',
        (tester) async {
          // Different, because Flutter keeps the images in memory.
          final image = 'https://image/$loading.jpg';
          setUpApp(defaultSite, {
            1: EpisodeInfo(image: image),
            12: const EpisodeInfo(),
          });
          CachedNetworkImageProvider.defaultCacheManager = FakeImages(
            loading: loading,
          );
          await tester.openApp();
          await tester.tapAndSettle(find.text('day-1').last);

          expect(find.text('Episodio 1'), findsOneWidget);
          expect(find.text('Episodio 12'), findsOneWidget);
          final images = tester
              .widgetList<CoverImage>(find.byType(CoverImage))
              .where((widget) => widget.url == image);
          expect(images, hasLength(loading ? 1 : 0));
        },
      );
    }

    testWidgets('changes server', (tester) async {
      await tester.openApp();
      await tester.tapAndSettle(find.text('day-1').last);
      await tester.tapAndSettle(find.byIcon(Icons.dns_outlined));
      await tester.tapAndSettle(find.text('Streamtape'));
      await tester.tapAndSettle(find.text('Chiudi'));

      expect(find.text('Server: Streamtape'), findsOneWidget);
    });
  });

  testWidgets('the theme changes from the options', (tester) async {
    await tester.openApp();
    await tester.tapAndSettle(tab(Icons.tune_rounded));
    await tester.tapAndSettle(slidingTab('Nero AMOLED'));

    final context = tester.element(slidingTab('Nero AMOLED'));
    expect(context.read<AppTheme>().type, TypeTheme.amoled);
    expect(context.colors.surface, Colors.black);
  });

  testWidgets('going back from another tab returns to the home', (
    tester,
  ) async {
    await tester.openApp();
    await tester.tapAndSettle(tab(Icons.tune_rounded));
    expect(find.text('Tema').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.settle();

    expect(find.text('Tema').hitTestable(), findsNothing);
    expect(find.text('Primo nella top di oggi').hitTestable(), findsOneWidget);
  });

  testWidgets('on a tablet the bar is at the side, also inside an anime', (
    tester,
  ) async {
    await tester.openApp(tablet);
    await tester.tapAndSettle(find.text('day-1').last);
    expect(find.text('Guarda episodio 1'), findsOneWidget);
    expect(find.text('Episodio 1'), findsOneWidget);

    await tester.tapAndSettle(find.text('Opzioni').last);
    expect(find.text('Guarda episodio 1'), findsNothing);
    expect(find.text('Tema').hitTestable(), findsOneWidget);
  });

  group('with a remote control', () {
    /// The text of the element with the focus.
    String focusedText(WidgetTester tester) {
      final focused = FocusManager.instance.primaryFocus!.context!;
      return tester
          .widgetList<Text>(
            find.descendant(
              of: find.byElementPredicate((element) => element == focused),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data)
          .join(' ');
    }

    Future<void> press(
      WidgetTester tester,
      List<LogicalKeyboardKey> keys,
    ) async {
      for (final key in keys) {
        await tester.pressKey(key);
      }
    }

    const up = LogicalKeyboardKey.arrowUp;
    const down = LogicalKeyboardKey.arrowDown;
    const left = LogicalKeyboardKey.arrowLeft;
    const right = LogicalKeyboardKey.arrowRight;
    const ok = LogicalKeyboardKey.select;

    testWidgets('the home follows the focused anime', (tester) async {
      await tester.openApp(television);
      expect(focusedText(tester), '1 day-1');
      // On its card, and at the top of the page.
      expect(find.text('day-1'), findsNWidgets(2));

      await press(tester, [right]);
      expect(focusedText(tester), '2 day-2');
      await press(tester, [down]);
      expect(focusedText(tester), contains('week-'));
      await press(tester, [up]);
      expect(focusedText(tester), contains('day-'));
    });

    testWidgets('the bar opens on the current page, and closes going back', (
      tester,
    ) async {
      await tester.openApp(television);
      await press(tester, [down]);
      expect(find.text('Opzioni'), findsNothing);

      await press(tester, [left]);
      expect(focusedText(tester), 'Home');
      expect(find.text('Opzioni'), findsOneWidget);

      await press(tester, [up]);
      expect(focusedText(tester), 'Home');
      // On the row where the user was.
      await press(tester, [right]);
      expect(focusedText(tester), '1 week-1');
      expect(find.text('Opzioni'), findsNothing);
    });

    testWidgets('the bar changes page', (tester) async {
      await tester.openApp(television);
      await press(tester, [left, down, down, down, ok]);
      expect(find.text('Tema'), findsOneWidget);

      await press(tester, [right]);
      expect(focusedText(tester), isNot('Opzioni'));
    });

    testWidgets('an anime opens on its main button, with all the actions', (
      tester,
    ) async {
      await tester.openApp(television);
      await press(tester, [ok]);
      expect(focusedText(tester), 'Guarda episodio 1');

      // The font of the tests is wide: the buttons may take two lines.
      await press(tester, [down]);
      if (focusedText(tester) == 'Dettagli') await press(tester, [down]);
      expect(focusedText(tester), startsWith('Episodio'));
      await tester.sendKeyDownEvent(ok);
      await tester.sendKeyRepeatEvent(ok);
      await tester.sendKeyUpEvent(ok);
      await tester.settle();
      expect(find.text('Commenti'), findsOneWidget);
      expect(find.textContaining('Apri con'), findsOneWidget);
      expect(focusedText(tester), 'Guarda');
    });

    testWidgets('the search field can be passed over', (tester) async {
      await tester.openApp(television);
      await press(tester, [left, down, ok, right, up, up, up]);
      expect(tester.testTextInput.isVisible, isFalse);

      while (!focusedText(tester).contains('Cerca un titolo')) {
        await press(tester, [left]);
      }
      await press(tester, [ok]);
      expect(tester.testTextInput.isVisible, isTrue);

      await press(tester, [down]);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  });
}
