import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/widgets/press_fill.dart';
import 'package:miru_anime/widgets/pressable.dart';

void main() {
  late List<String> events;

  setUp(() => events = []);

  Future<void> show(WidgetTester tester, {bool withLongPress = true}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: Pressable.outlined(
              onTap: () => events.add('tap'),
              onLongPress: withLongPress ? () => events.add('long') : null,
              onFocus: () => events.add('focus'),
              autofocus: true,
              radius: 8,
              child: const Text('button'),
            ),
          ),
        ),
      );

  final ring = find.byKey(const ValueKey('focusRing'));

  testWidgets('answers to a finger', (tester) async {
    await show(tester);
    events.clear();
    await tester.tap(find.text('button'));
    await tester.longPress(find.text('button'));

    expect(events, ['tap', 'long']);
  });

  testWidgets('a short press of the confirmation key is a tap', (tester) async {
    await show(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);

    expect(events, ['focus', 'tap']);
  });

  testWidgets('holding the confirmation key is a long press', (tester) async {
    await show(tester);
    events.clear();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);

    expect(events, ['long']);
  });

  testWidgets('without a long press, holding the key is a tap', (tester) async {
    await show(tester, withLongPress: false);
    events.clear();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);

    expect(events, ['tap']);
  });

  testWidgets('a key pressed on another element is ignored', (tester) async {
    await show(tester);
    events.clear();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);

    expect(events, isEmpty);
  });

  testWidgets('shows the focus only when there is no finger', (tester) async {
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
    await show(tester);
    await tester.pump();
    expect(ring, findsNothing);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    await tester.pump();
    expect(ring, findsOneWidget);
  });

  final fill = find.descendant(
    of: find.byType(PressFill),
    matching: find.byType(CustomPaint),
  );

  /// How many of the points of the button have the color of the press.
  Future<double> filled(WidgetTester tester) async {
    if (fill.evaluate().isEmpty) return 0;
    final size = tester.getSize(fill);
    final painter = tester.widget<CustomPaint>(fill).painter!;
    return (await tester.runAsync(() async {
      final recorder = PictureRecorder();
      painter.paint(Canvas(recorder), size);
      final image = await recorder.endRecording().toImage(
        size.width.ceil(),
        size.height.ceil(),
      );
      final bytes = (await image.toByteData())!;
      var count = 0;
      for (var i = 3; i < bytes.lengthInBytes; i += 4) {
        if (bytes.getUint8(i) > 8) count++;
      }
      return count / (image.width * image.height);
    }))!;
  }

  testWidgets('fills with color while it is held', (tester) async {
    await show(tester, withLongPress: false);
    expect(await filled(tester), 0);

    final finger = await tester.startGesture(
      tester.getTopLeft(find.text('button')) + const Offset(2, 2),
    );
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 60));
    final atStart = await filled(tester);
    expect(atStart, inExclusiveRange(0, 0.9));
    await tester.pump(const Duration(milliseconds: 500));
    expect(await filled(tester), greaterThan(0.95));
    // It stays for as long as the finger does.
    await tester.pump(const Duration(seconds: 2));
    expect(await filled(tester), greaterThan(0.95));

    await finger.up();
    await tester.pumpAndSettle();
    expect(await filled(tester), 0);
    expect(events, contains('tap'));
  });

  testWidgets('a quick tap is seen for a moment', (tester) async {
    await show(tester);
    await tester.tap(find.text('button'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(await filled(tester), greaterThan(0.5));
    await tester.pumpAndSettle();
    expect(await filled(tester), 0);
  });

  testWidgets('a remote control sees only the focus', (tester) async {
    await show(tester, withLongPress: false);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(await filled(tester), 0);
    expect(ring, findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(await filled(tester), 0);
    expect(events, contains('tap'));
  });

  testWidgets('the start of a scroll does not leave the color', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: [
            Pressable.outlined(
              onTap: () => events.add('tap'),
              radius: 8,
              child: const SizedBox(height: 80, child: Text('button')),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final finger = await tester.startGesture(
      tester.getCenter(find.text('button')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await finger.moveBy(const Offset(0, -40));
    await finger.up();
    await tester.pumpAndSettle();
    expect(await filled(tester), 0);
    expect(events, isEmpty);
  });

  testWidgets('it never takes the focus from the page above', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final version = ValueNotifier(1);
    addTearDown(version.dispose);
    Widget button(String label) => Pressable.outlined(
      onTap: () => events.add(label),
      autofocus: true,
      radius: 8,
      child: Text(label),
    );
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: ValueListenableBuilder(
          valueListenable: version,
          builder: (_, value, _) =>
              Center(key: ValueKey(value), child: button('below $value')),
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => Center(child: button('above'))),
    );
    await tester.pumpAndSettle();

    // The page below changes, and what had its focus is gone.
    version.value = 2;
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(events, ['above']);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(events, ['above', 'below 2']);
  });
}
