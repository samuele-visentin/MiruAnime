import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/utils/navigation.dart';

import '../support/app.dart';

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  final first = find.text('first');
  final second = find.byKey(const ValueKey('second'));

  /// The second page is a list that scrolls to the side.
  Future<void> open(
    WidgetTester tester, {
    Size size = phone,
    bool fullscreen = false,
  }) async {
    tester.useScreen(size);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('first'))),
    );
    openPage(
      tester.element(first),
      Scaffold(
        key: const ValueKey('second'),
        body: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemBuilder: (_, index) =>
              SizedBox(width: 100, child: Text('$index')),
        ),
      ),
      fullscreen: fullscreen,
    );
    await tester.pump();
  }

  Future<void> swipe(WidgetTester tester, {required double from}) async {
    await tester.dragFrom(Offset(from, 300), const Offset(300, 0));
    await tester.pumpAndSettle();
  }

  for (final (name, size) in [('iPhone', phone), ('iPad', tablet)]) {
    group('on $name', () {
      testWidgets('a swipe from the side goes back', (tester) async {
        await open(tester, size: size);
        await tester.pumpAndSettle();
        await tester.dragFrom(
          const Offset(5, 300),
          Offset(size.width * 0.7, 0),
        );
        await tester.pumpAndSettle();

        expect(second, findsNothing);
        expect(first, findsOneWidget);
      }, variant: ios);

      testWidgets('a short swipe leaves the page open', (tester) async {
        await open(tester, size: size);
        await tester.pumpAndSettle();
        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(30, 0));
        await gesture.moveBy(const Offset(60, 0));
        await tester.pump();
        // The page follows the finger.
        expect(tester.getTopLeft(second).dx, greaterThan(50));

        await tester.pump(const Duration(seconds: 1));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(second), Offset.zero);
      }, variant: ios);

      testWidgets('a list scrolls without closing the page', (tester) async {
        await open(tester, size: size);
        await tester.pumpAndSettle();
        await tester.dragFrom(const Offset(320, 300), const Offset(-250, 0));
        await tester.pumpAndSettle();
        expect(find.text('0').hitTestable(), findsNothing);
        await swipe(tester, from: 60);

        expect(find.text('0').hitTestable(), findsOneWidget);
        expect(second, findsOneWidget);
      }, variant: ios);

      testWidgets('a full screen page has no swipe', (tester) async {
        await open(tester, size: size, fullscreen: true);
        await tester.pumpAndSettle();
        await swipe(tester, from: 5);

        expect(second, findsOneWidget);
      }, variant: ios);
    });
  }

  testWidgets('on iPhone the page comes from the right', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 100));

    final position = tester.getTopLeft(second);
    expect(position.dx, greaterThan(0));
    expect(position.dy, 0);
  }, variant: ios);

  testWidgets('on iPad the pages stay still', (tester) async {
    await open(tester, size: tablet);
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getTopLeft(second), Offset.zero);
    expect(tester.getTopLeft(first), Offset.zero);
  }, variant: ios);

  testWidgets('on Android the page comes from the bottom', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final position = tester.getTopLeft(second);
    expect(position.dx, 0);
    expect(position.dy, greaterThan(0));

    await tester.pumpAndSettle();
    await swipe(tester, from: 5);
    expect(second, findsOneWidget);
    expect(find.byType(CupertinoPageTransition), findsNothing);
  }, variant: android);
}
