import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/scroll_edge.dart';

import '../support/app.dart';

void main() {
  late int taps;
  setUp(() => taps = 0);

  Future<void> show(
    WidgetTester tester, {
    Size size = phone,
    TargetPlatform platform = TargetPlatform.android,
    ThemeData? theme,
    Axis axis = Axis.vertical,
    int items = 50,
  }) {
    tester.useScreen(size);
    return tester.pumpWidget(
      MaterialApp(
        theme: (theme ?? themeAppPurple).copyWith(platform: platform),
        home: Scaffold(
          body: PageLayout(
            title: 'Commenti',
            builder: (_) => ListView(
              scrollDirection: axis,
              children: [
                for (var i = 0; i < items; i++)
                  GestureDetector(
                    onTap: () => taps++,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox.square(dimension: 80, child: Text('$i')),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> scroll(WidgetTester tester, Offset offset) async {
    await tester.drag(find.byType(ListView), offset);
    await tester.pumpAndSettle();
  }

  Color barColor(WidgetTester tester) {
    final bar = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.text('Commenti'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return (bar.decoration! as BoxDecoration).color!;
  }

  final fade = find.descendant(
    of: find.byType(ScrollEdge),
    matching: find.byType(DecoratedBox),
  );
  final blur = find.byType(BackdropFilter);

  for (final theme in [themeAppPurple, themeAppAmoled]) {
    testWidgets('on Android the bar changes color, and goes back', (
      tester,
    ) async {
      await show(tester, theme: theme);
      expect(barColor(tester), theme.colorScheme.surface);
      expect(fade, findsNothing);

      await scroll(tester, const Offset(0, -200));
      expect(barColor(tester), theme.colorScheme.surfaceContainerLow);
      expect(fade, findsOneWidget);
      expect(blur, findsNothing);

      await scroll(tester, const Offset(0, 400));
      expect(barColor(tester), theme.colorScheme.surface);
      expect(fade, findsNothing);
    });

    testWidgets('on iOS the content is blurred under the same color', (
      tester,
    ) async {
      await show(tester, theme: theme, platform: TargetPlatform.iOS);
      expect(blur, findsNothing);

      await scroll(tester, const Offset(0, -200));
      expect(barColor(tester), theme.colorScheme.surface);
      expect(fade, findsOneWidget);
      expect(blur, findsWidgets);
    });
  }

  testWidgets('on television nothing covers the content', (tester) async {
    await show(tester, size: television);
    await scroll(tester, const Offset(0, -200));

    expect(fade, findsNothing);
    expect(blur, findsNothing);
  });

  testWidgets('the lists that go sideways do not count', (tester) async {
    await show(tester, axis: Axis.horizontal);
    await scroll(tester, const Offset(-200, 0));

    expect(barColor(tester), themeAppPurple.colorScheme.surface);
    expect(fade, findsNothing);
  });

  testWidgets('it disappears with a new content that is short', (tester) async {
    await show(tester);
    await scroll(tester, const Offset(0, -200));
    await show(tester, items: 1);
    await tester.pumpAndSettle();

    expect(barColor(tester), themeAppPurple.colorScheme.surface);
    expect(fade, findsNothing);
  });

  testWidgets('what is under the fade can still be pressed', (tester) async {
    await show(tester);
    await scroll(tester, const Offset(0, -200));
    final top = tester.getTopLeft(find.byType(ListView));
    await tester.tapAt(top + const Offset(40, 5));

    expect(taps, 1);
  });
}
