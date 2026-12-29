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

  test('the M is the one of the splash screen of Android', () {
    String read(String path) =>
        File('android/app/src/main/res/$path').readAsStringSync();
    final logo = read('drawable/launch_logo.xml');

    expect(logo, contains('"${LaunchLogo.mPath}"'));
    expect(logo, contains('translateX="${LaunchLogo.mShift}"'));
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
    test('on a $name the M starts in the center, and then the logo is', () {
      Rect boundsAt(double time, Path path) => path
          .transform(LaunchPainter.transformAt(time, size).storage)
          .getBounds();
      final center = size.center(Offset.zero);

      final m = boundsAt(0, LaunchPainter.mAt(0));
      expect(m.center.dx, moreOrLessEquals(center.dx, epsilon: 0.2));
      expect(m.center.dy, moreOrLessEquals(center.dy, epsilon: 0.2));
      expect(m.width, moreOrLessEquals(122.1, epsilon: 0.1));

      final logo = boundsAt(
        0.45,
        LaunchPainter.mAt(0.45),
      ).expandToInclude(boundsAt(0.45, LaunchPainter.aAt(0.45)));
      expect(logo.center.dx, moreOrLessEquals(center.dx, epsilon: 0.2));
      expect(logo.width, moreOrLessEquals(160, epsilon: 0.1));
    });
  }

  test('the A comes out from under the M', () {
    // Visible in the final logo, on the leg of the M and out of it.
    const onLeg = Offset(168, 170);
    const outside = Offset(212, 110);
    final m = LaunchPainter.mAt(0);
    expect(m.contains(onLeg), isTrue);
    expect(LaunchPainter.aAt(0).getBounds().width, lessThan(1));

    expect(LaunchPainter.mAt(0.45).contains(onLeg), isFalse);
    final a = LaunchPainter.aAt(0.45);
    expect(a.contains(onLeg), isTrue);
    expect(a.contains(outside), isTrue);

    // Under it, not over: a point is never in both letters.
    for (var time = 0.0; time <= 0.5; time += 0.05) {
      final (m, a) = (LaunchPainter.mAt(time), LaunchPainter.aAt(time));
      for (var x = 60.3; x < 230; x += 3) {
        for (var y = 100.3; y < 190; y += 3) {
          final point = Offset(x, y);
          expect(
            m.contains(point) && a.contains(point),
            isFalse,
            reason: '$point at $time',
          );
        }
      }
    }
    // Nothing is left of the end of the leg.
    expect(
      LaunchPainter.mAt(0.45).getBounds().right,
      moreOrLessEquals(LaunchLogo.cutEnd.dx, epsilon: 0.1),
    );
  });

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
