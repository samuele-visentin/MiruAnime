import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/glass.dart';

/// The contrast between two colors, as WCAG defines it: from 1 to 21.
double contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance(), b.computeLuminance());
  final (light, dark) = first > second ? (first, second) : (second, first);
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  /// The minimum contrast of a text, and of the shape of an element.
  const minText = 4.5;
  const minShape = 3.0;

  for (final (name, theme) in [
    ('purple', themeAppPurple),
    ('amoled', themeAppAmoled),
  ]) {
    group('$name theme', () {
      final colors = theme.colorScheme;

      test('texts can be read on every background', () {
        for (final background in [
          colors.surface,
          colors.surfaceContainerLow,
          colors.surfaceContainer,
        ]) {
          for (final text in [
            colors.onSurface,
            colors.onSurfaceVariant,
            colors.secondary,
          ]) {
            expect(contrast(text, background), greaterThan(minText));
          }
        }
        expect(
          contrast(colors.onPrimary, colors.primary),
          greaterThan(minText),
        );
        expect(contrast(colors.error, colors.surface), greaterThan(minText));
        for (final text in [colors.onInverseSurface, colors.inversePrimary]) {
          expect(contrast(text, colors.inverseSurface), greaterThan(minText));
        }
      });

      test('elements stand out from the page', () {
        expect(contrast(colors.outline, colors.surface), greaterThan(minShape));
        expect(
          contrast(colors.inverseSurface, colors.surfaceContainer),
          greaterThan(minShape),
        );
      });

      test('the glass can be read also over a white image', () {
        final glass = Color.alphaBlend(
          colors.surfaceContainerLow.withValues(alpha: Glass.opacity),
          Colors.white,
        );
        expect(contrast(colors.onSurface, glass), greaterThan(minText));
      });
    });
  }
}
