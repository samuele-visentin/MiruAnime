import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
