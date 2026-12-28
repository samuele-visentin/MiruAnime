import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';

import '../support/app.dart';

void main() {
  const options = ['Oggi', 'Settimana', 'Mese'];
  late List<String> chosen;

  Future<void> show(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    Size size = phone,
    bool expanded = true,
    bool autofocus = false,
    double textScale = 1,
  }) async {
    chosen = [];
    var selected = options.first;
    tester.useScreen(size);
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple.copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          // The height is free, like in the pages that scroll.
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Align(
                child: StatefulBuilder(
                  builder: (_, setState) => SegmentedTabs(
                    options: options,
                    labelOf: (option) => option,
                    selected: selected,
                    onSelected: (option) {
                      chosen.add(option);
                      setState(() => selected = option);
                    },
                    expanded: expanded,
                    autofocus: autofocus,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('a slide chooses only where it ends, on ${platform.name}', (
      tester,
    ) async {
      await show(tester, platform: platform);
      final start = tester.getCenter(slidingTab('Oggi'));
      final distance = tester.getCenter(slidingTab('Mese')) - start;
      await tester.timedDragFrom(
        start,
        distance,
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
      expect(chosen, ['Mese']);

      await tester.tap(slidingTab('Settimana'));
      await tester.pumpAndSettle();
      expect(chosen, ['Mese', 'Settimana']);
    });
  }

  testWidgets('a slide that comes back chooses nothing', (tester) async {
    await show(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(slidingTab('Oggi')),
    );
    for (final x in [30.0, 100.0, -60.0, -70.0]) {
      await gesture.moveBy(Offset(x, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(chosen, isEmpty);
  });

  testWidgets('without filling the page the tabs are all as wide as the '
      'widest one', (tester) async {
    await show(tester, size: tablet, expanded: false);
    final widths = {
      for (final option in options) tester.getSize(slidingTab(option)).width,
    };
    expect(widths, hasLength(1));
    expect(widths.single, lessThan(200));
    expect(
      widths.single,
      greaterThan(tester.getSize(find.text('Settimana').first).width),
    );
  });

  testWidgets('it grows with a bigger text', (tester) async {
    await show(tester);
    final height = tester.getSize(find.byType(SegmentedTabs<String>)).height;
    await show(tester, textScale: 3);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(SegmentedTabs<String>)).height,
      greaterThan(height),
    );
  });

  testWidgets('the remote control reaches every tab', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await show(tester, size: television, expanded: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    for (final _ in options.skip(1)) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('focusRing')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
    }
    expect(chosen, ['Settimana', 'Mese']);
  });

  testWidgets('the current tab can start with the focus', (tester) async {
    await show(tester, size: television, autofocus: true);
    for (final key in [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.select,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
    expect(chosen, ['Settimana']);
  });
}
