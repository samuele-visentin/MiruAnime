import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/pages/anime_page/anime_skeleton.dart';
import 'package:miru_anime/widgets/skeleton.dart';
import 'package:shimmer/shimmer.dart';

import '../support/app.dart';

void main() {
  Future<void> show(WidgetTester tester, Size size, Widget child) {
    tester.useScreen(size);
    return tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(body: child),
      ),
    );
  }

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('television', television),
  ]) {
    testWidgets('the loading pages fit on a $name', (tester) async {
      for (final child in const [
        AnimeGridSkeleton(),
        AnimePageSkeleton(),
        ListSkeleton(itemHeight: 80),
      ]) {
        await show(tester, size, child);
        expect(tester.takeException(), isNull);
        expect(find.byType(SkeletonBox), findsWidgets);
      }
    });
  }

  testWidgets('the light is out of sight when the animation starts over', (
    tester,
  ) async {
    await show(tester, phone, const ListSkeleton(itemHeight: 80));
    final gradient =
        tester.widget<Shimmer>(find.byType(Shimmer)).gradient as LinearGradient;

    // The band doesn't change along the height of the screen, and its ends have
    // the color of the boxes.
    expect(gradient.begin, Alignment.centerLeft);
    expect(gradient.end, Alignment.centerRight);
    expect(gradient.colors.first, gradient.colors.last);
    expect(gradient.stops!.first, greaterThanOrEqualTo(1 / 3));
    expect(gradient.stops!.last, lessThanOrEqualTo(2 / 3));
  });
}
