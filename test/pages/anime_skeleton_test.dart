import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/pages/anime_page/anime_skeleton.dart';
import 'package:miru_anime/widgets/skeleton.dart';

import '../support/app.dart';

void main() {
  for (final size in [
    const Size(360, 640),
    phone,
    const Size(430, 932),
    tablet,
    television,
  ]) {
    testWidgets('it fills about two thirds of a screen of $size', (
      tester,
    ) async {
      tester.useScreen(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: themeAppPurple,
          home: const Scaffold(body: AnimePageSkeleton()),
        ),
      );
      final boxes = find.byType(SkeletonBox);
      final bottom = [
        for (var i = 0; i < boxes.evaluate().length; i++)
          tester.getRect(boxes.at(i)).bottom,
      ].reduce((a, b) => a > b ? a : b);

      expect(bottom / size.height, inInclusiveRange(0.55, 0.78));
      expect(tester.takeException(), isNull);
    });
  }
}
