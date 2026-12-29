import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/widgets/launch_animation.dart';

import '../support/app.dart';

void main() {
  final animation = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is LaunchPainter,
  );
  var taps = 0;

  setUp(() => taps = 0);

  Future<void> show(WidgetTester tester, {bool reduced = false}) =>
      tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: LaunchAnimation(child: child!),
          ),
          home: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const Center(child: Text('Pagina')),
          ),
        ),
      );

  test('the logo is the one of the splash screen of Android', () {
    String read(String path) =>
        File('android/app/src/main/res/$path').readAsStringSync();
    final logo = read('drawable/launch_logo.xml');

    expect(logo, contains('"${LaunchLogo.mPath}"'));
    expect(logo, contains('"${LaunchLogo.aPath}"'));
    final color = LaunchLogo.background.toARGB32().toRadixString(16);
    expect(
      read('values/colors.xml').toLowerCase(),
      contains('#${color.substring(2)}<'),
    );
  });

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('television', television),
  ]) {
    test('on a $name it goes from the splash screen to the whole page', () {
      // The logo is in the center, with its size.
      final start = LaunchPainter.transformAt(0, size);
      const corner = Offset(64, 100.89);
      final moved = MatrixUtils.transformPoint(start, corner);
      final expected =
          size.center(Offset.zero) + corner - const Offset(144, 144);
      expect(moved.dx, moreOrLessEquals(expected.dx, epsilon: 0.01));
      expect(moved.dy, moreOrLessEquals(expected.dy, epsilon: 0.01));

      final window = LaunchPainter.windowAt(1, size);
      for (final point in [
        Offset.zero,
        Offset(size.width, 0),
        Offset(0, size.height),
        Offset(size.width, size.height),
      ]) {
        expect(window.contains(point), isTrue, reason: '$point');
      }
    });
  }

  testWidgets('the page is there from the first frame, and is kept', (
    tester,
  ) async {
    await show(tester);
    expect(animation, findsOneWidget);
    final page = tester.element(find.text('Pagina'));

    await tester.pump();
    await tester.pump(LaunchAnimation.duration ~/ 2);
    expect(animation, findsOneWidget);
    await tester.pump(LaunchAnimation.duration);
    await tester.pump();

    expect(animation, findsNothing);
    expect(tester.element(find.text('Pagina')), same(page));
    await tester.tap(find.text('Pagina'));
    expect(taps, 1);
  });

  testWidgets('a touch ends it, and does not press what is under it', (
    tester,
  ) async {
    await show(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();

    expect(animation, findsNothing);
    expect(taps, 0);
  });

  testWidgets('it is not shown to who prefers less motion', (tester) async {
    await show(tester, reduced: true);

    expect(animation, findsNothing);
    expect(find.text('Pagina'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
