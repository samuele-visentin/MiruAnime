import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/section_title.dart';

void main() {
  for (final (name, theme) in [
    ('purple', themeAppPurple),
    ('black', themeAppAmoled),
  ]) {
    testWidgets('has the color of the $name theme, readable', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: SectionTitle('Titolo')),
        ),
      );
      final colors = theme.colorScheme;
      final color = tester.widget<Text>(find.text('Titolo')).style!.color!;

      expect(color, colors.secondary);
      expect(color, isNot(colors.onSurface));
      final contrast =
          (color.computeLuminance() + 0.05) /
          (colors.surface.computeLuminance() + 0.05);
      expect(contrast, greaterThan(4.5));
    });
  }
}
