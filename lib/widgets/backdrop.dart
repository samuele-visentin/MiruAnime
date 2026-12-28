import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/cover_image.dart';

/// A big image in the top right corner of a television, that fades into the
/// page.
class TvBackdrop extends StatelessWidget {
  static const _width = 645.0;
  static const _height = 330.0;

  final String url;
  const TvBackdrop(this.url, {super.key});

  @override
  Widget build(BuildContext context) {
    final background = context.colors.surface;
    final transparent = background.withValues(alpha: 0);
    return Align(
      alignment: Alignment.topRight,
      child: SizedBox(
        width: _width,
        height: _height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: CoverImage(
                key: ValueKey(url),
                url: url,
                width: _width,
                height: _height,
                radius: 0,
              ),
            ),
            // The titles go over the image too.
            ColoredBox(color: background.withValues(alpha: 0.35)),
            _fade(Alignment.centerLeft, Alignment.centerRight, [
              background,
              transparent,
            ]),
            _fade(Alignment.bottomCenter, Alignment.topCenter, [
              background,
              transparent,
            ]),
          ],
        ),
      ),
    );
  }

  Widget _fade(Alignment begin, Alignment end, List<Color> colors) =>
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: colors,
            stops: const [0.02, 0.75],
          ),
        ),
      );
}
