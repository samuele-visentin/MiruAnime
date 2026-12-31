import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/widgets/pressable.dart';

import '../support/app.dart';
import '../support/objectbox.dart';
import '../support/site_pages.dart';

String _dubbed(String title) => item(
  title,
).replaceFirst('</a>', '<div class="status"><div class="dub"></div></div></a>');

String _site(Uri uri) => switch (uri.path) {
  '/upcoming/' =>
    '<div class="horiznav_nav"><ul><li><a href="/upcoming/2027/winter">'
        'Inverno 2027</a></li></ul></div>',
  '/upcoming/2027/winter' =>
    '<div class="film-listnext">${item('Uno')}${item('Due')}</div>'
        '<div class="film-listnext">${item('Tre')}</div>',
  // The anime that is wanted is in the second page.
  '/filter' when uri.queryParameters['season'] == 'winter' => listPage([
    uri.queryParameters['page'] == '2' ? 'Due' : 'Altro',
  ], maxPage: 2),
  '/filter' => listPage(['Filtrato']),
  '/updated' when uri.queryParameters['page'] == '2' =>
    '<div class="film-list">${_dubbed('Doppio')}</div>'
        '<span class="total">2</span>',
  '/updated' => listPage(['Sub'], maxPage: 2),
  _ => defaultSite(uri),
};

void main() {
  if (objectBoxMissing != null) {
    test('filters', () {}, skip: objectBoxMissing);
    return;
  }

  setUp(() => setUpApp(_site));

  Finder button() => find.byWidgetPredicate(
    (widget) =>
        widget is Icon &&
        (widget.icon == Icons.filter_alt_outlined ||
            widget.icon == Icons.filter_alt_rounded),
  );

  Future<void> openList(WidgetTester tester, String name) async {
    await tester.openApp();
    await tester.tapAndSettle(
      find.byWidgetPredicate(
        (widget) =>
            widget is Pressable && widget.semanticLabel == AppTab.explore.label,
      ),
    );
    await tester.tapAndSettle(find.text(name).last);
  }

  Future<void> chooseDubbed(WidgetTester tester) async {
    await tester.tapAndSettle(button());
    await tester.tapAndSettle(find.text('Sottotitoli'));
    await tester.tapAndSettle(find.text('Doppiato'));
    await tester.tapAndSettle(find.text('Chiudi'));
  }

  testWidgets('a list is filtered, and goes back as it was', (tester) async {
    await openList(tester, 'In corso');
    expect(find.text('Primo'), findsOneWidget);
    expect(
      tester.getCenter(button()).dx,
      greaterThan(tester.getTopRight(find.text('In corso').last).dx),
    );

    await chooseDubbed(tester);
    await tester.tapAndSettle(find.text('Mostra'));
    expect(find.text('Filtrato'), findsOneWidget);
    expect(find.text('Primo'), findsNothing);

    await tester.tapAndSettle(button());
    await tester.tapAndSettle(find.text('Azzera'));
    await tester.tapAndSettle(find.text('Mostra'));
    expect(find.text('Primo'), findsOneWidget);
  });

  testWidgets('the last episodes go on until one passes', (tester) async {
    await openList(tester, 'Ultimi episodi');
    await chooseDubbed(tester);
    await tester.tapAndSettle(find.text('Mostra'));

    expect(find.text('Sub'), findsNothing);
    expect(find.text('Doppio'), findsOneWidget);
  });

  testWidgets('a season is filtered inside its types', (tester) async {
    await openList(tester, 'Prossime uscite');
    expect(button(), findsNothing);
    await tester.tapAndSettle(find.text('Inverno 2027'));
    expect(find.text('Uno'), findsOneWidget);

    await chooseDubbed(tester);
    await tester.tapAndSettle(find.text('Mostra'));
    expect(find.text('Uno'), findsNothing);
    expect(find.text('Altro'), findsNothing);
    expect(find.text('Due'), findsOneWidget);
  });

  testWidgets('works with a remote control', (tester) async {
    const up = LogicalKeyboardKey.arrowUp;
    const down = LogicalKeyboardKey.arrowDown;
    const ok = LogicalKeyboardKey.select;
    bool isFocused(String text) => find
        .descendant(
          of: find.byElementPredicate(
            (element) => element == FocusManager.instance.primaryFocus!.context,
          ),
          matching: find.text(text),
        )
        .evaluate()
        .isNotEmpty;

    await tester.openApp(television);
    for (final key in [LogicalKeyboardKey.arrowLeft, down, ok]) {
      await tester.pressKey(key);
    }
    await tester.tapAndSettle(find.text('In corso').last);
    expect(isFocused('Primo'), isTrue);

    await tester.pressKey(up);
    expect(isFocused('Filtri'), isTrue);
    await tester.pressKey(ok);
    expect(isFocused('Generi'), isTrue);
    while (!isFocused('Sottotitoli')) {
      await tester.pressKey(down);
    }
    await tester.pressKey(ok);
    expect(isFocused('Subbato'), isTrue);
    for (final key in [down, ok, down]) {
      await tester.pressKey(key);
    }
    expect(isFocused('Chiudi'), isTrue);
    await tester.pressKey(ok);
    for (
      var i = 0;
      i < 10 && !isFocused('Azzera') && !isFocused('Mostra');
      i++
    ) {
      await tester.pressKey(down);
    }
    if (isFocused('Azzera')) {
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
    }
    expect(isFocused('Mostra'), isTrue);
    await tester.pressKey(ok);
    expect(find.text('Filtrato'), findsOneWidget);
    expect(isFocused('Filtri · 1'), isTrue);
    await tester.pressKey(down);
    expect(isFocused('Filtrato'), isTrue);
  });
}
