import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/fixed_image_view.dart';

void main() {
  const image = Key('image');
  const height = 300.0;
  final list = find.byType(ListView);

  Future<void> show(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    ScrollController? controller,
    VoidCallback? onTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: themeAppPurple.copyWith(platform: platform),
      home: FixedImageView(
        image: const ColoredBox(key: image, color: Colors.red),
        imageHeight: height,
        child: ListView(
          controller: controller,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: const SizedBox(height: height, child: Text('Titolo')),
            ),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < 9; i++)
                    SizedBox(width: 300, child: Text('Card $i')),
                ],
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  );

  /// Where the fade starts: it is the first pixel of the page.
  double fadeTop(WidgetTester tester) => tester
      .getTopLeft(
        find.descendant(
          of: find.byType(FixedImageView),
          matching: find.byType(DecoratedBox),
        ),
      )
      .dy;

  testWidgets('the image stays still while the page goes over it', (
    tester,
  ) async {
    await show(tester);
    final before = tester.getRect(find.byKey(image));
    final title = tester.getTopLeft(find.text('Titolo')).dy;
    expect(before.top, 0);
    expect(before.height, height);

    await tester.drag(list.first, const Offset(0, -120));
    await tester.pump();

    expect(tester.getRect(find.byKey(image)), before);
    final moved = tester.getTopLeft(find.text('Titolo')).dy - title;
    expect(moved, lessThan(-50));
    // The text has always the same color behind.
    expect(fadeTop(tester), moved);
  });

  testWidgets('the image is not painted once it is covered', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await show(tester, controller: controller);

    controller.jumpTo(height + 50);
    await tester.pump();
    expect(find.byKey(image), findsNothing);

    controller.jumpTo(0);
    await tester.pump();
    expect(find.byKey(image), findsOneWidget);
  });

  testWidgets('it covers what the page left at its last position', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 100);
    addTearDown(controller.dispose);
    await show(tester, controller: controller);
    await tester.pump();

    expect(fadeTop(tester), -100);
  });

  testWidgets('pulled down on iOS, the image grows with the page', (
    tester,
  ) async {
    await show(tester, platform: TargetPlatform.iOS);
    final gesture = await tester.startGesture(const Offset(200, 100));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();

    final pulled = fadeTop(tester);
    expect(pulled, greaterThan(20));
    final rect = tester.getRect(find.byKey(image));
    expect(rect.top, 0);
    expect(rect.height, moreOrLessEquals(height + pulled));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(image)).height, height);
  });

  testWidgets('the lists that go sideways do not move it', (tester) async {
    await show(tester);
    await tester.drag(find.text('Card 0'), const Offset(-200, 0));
    await tester.pump();

    expect(fadeTop(tester), 0);
  });

  testWidgets('what is over the image can be pressed', (tester) async {
    var taps = 0;
    await show(tester, onTap: () => taps++);
    await tester.tapAt(const Offset(300, 250));

    expect(taps, 1);
  });
}
