import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/site_pages.dart';

void main() {
  final button = find.byIcon(Icons.dns_outlined);

  Future<AnimeDetails> show(
    WidgetTester tester,
    Size size, {
    bool otherServer = true,
    int episodes = 2,
  }) async {
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    tester.useScreen(size);
    final details = (await tester.runAsync(
      () => openDetails(
        body: animePage(
          otherServer: otherServer,
          episodes: [for (var i = 1; i <= episodes; i++) '$i'],
        ),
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
    await tester.pumpAndSettle();
    return details;
  }

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('television', television),
  ]) {
    group('on a $name', () {
      testWidgets('it changes the server', (tester) async {
        final details = await show(tester, size);
        expect(details.servers, hasLength(2));
        final first = details.server!;

        // It floats in the corner.
        final position = tester.getRect(
          find.ancestor(of: button, matching: find.byType(AppButton)),
        );
        expect(position.right, greaterThan(size.width - 40));
        expect(position.right, lessThan(size.width));
        expect(position.top, greaterThan(size.height * 0.75));

        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Streamtape'));
        await tester.tap(find.text('Chiudi'));
        await tester.pumpAndSettle();

        expect(details.server, isNot(first));
        expect(find.text('Server: Streamtape'), findsOneWidget);
      });

      testWidgets('it is hidden with only one server', (tester) async {
        await show(tester, size, otherServer: false);

        expect(button, findsNothing);
      });
    });
  }

  testWidgets('the remote control reaches it, and goes back', (tester) async {
    await show(tester, television);
    bool isFocused() {
      final focused = FocusManager.instance.primaryFocus!.context!;
      return find
          .descendant(
            of: find.byElementPredicate((element) => element == focused),
            matching: button,
          )
          .evaluate()
          .isNotEmpty;
    }

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    expect(isFocused(), isFalse);
    // After the other buttons and the episodes, there is the one in the corner.
    var presses = 0;
    while (!isFocused() && presses < 5) {
      await press(LogicalKeyboardKey.arrowDown);
      presses++;
    }
    expect(isFocused(), isTrue);
    expect(presses, greaterThan(1));
    await press(LogicalKeyboardKey.arrowUp);
    expect(isFocused(), isFalse);
  });

  for (final episodes in [1, 5, 9, 10, 12, 25]) {
    testWidgets('it is reached going down through $episodes episodes', (
      tester,
    ) async {
      await show(tester, television, episodes: episodes);
      final ring = find.descendant(
        of: find.ancestor(of: button, matching: find.byType(AppButton)),
        matching: find.byKey(const ValueKey('focusRing')),
      );

      for (var i = 0; i < 12 && ring.evaluate().isEmpty; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
      }

      expect(ring, findsOneWidget);
    });
  }
}
