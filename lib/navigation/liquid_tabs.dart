import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/lens_motion.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:provider/provider.dart';

/// Tabs that can be changed by sliding a finger over them, like in the bars of
/// iOS: a lens of glass follows the finger, and stops on the nearest tab.
///
/// The lens is only a light shape, without a blur of its own, because it is
/// drawn again at every frame.
class LiquidTabs extends StatefulWidget {
  final List<AppTab> tabs;
  final Widget Function(AppTab tab, {required bool isSelected}) itemBuilder;
  const LiquidTabs({super.key, required this.tabs, required this.itemBuilder});

  @override
  State<LiquidTabs> createState() => _LiquidTabsState();
}

class _LiquidTabsState extends State<LiquidTabs>
    with SingleTickerProviderStateMixin {
  /// How far the lens goes out of the first and the last tab.
  static const _overshoot = 0.08;

  late final _motion = LensMotion(this);
  late CurrentTab _current;

  /// The tab under the finger that slides, if any.
  int? _hovered;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current = context.watch<CurrentTab>();
    _motion.isStill =
        MediaQuery.disableAnimationsOf(context) ||
        View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
    if (_hovered == null) _rest();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// The lens goes to the current tab, or disappears if it isn't here.
  void _rest() {
    final index = widget.tabs.indexOf(_current.value);
    index < 0 ? _motion.hide() : _motion.moveTo(index.toDouble());
  }

  void _slideTo(double x) {
    final last = widget.tabs.length - 1;
    final position = x / context.size!.width * widget.tabs.length - 0.5;
    final nearest = position.round().clamp(0, last);
    if (nearest != _hovered) {
      if (_hovered != null) HapticFeedback.selectionClick();
      _hovered = nearest;
    }
    _motion.moveTo(
      _motion.isStill
          ? nearest.toDouble()
          : position.clamp(-_overshoot, last + _overshoot),
    );
  }

  void _endSlide({required bool isCanceled}) {
    final hovered = _hovered;
    if (hovered == null) return;
    _hovered = null;
    if (!isCanceled) openTab(context, _current, widget.tabs[hovered]);
    _rest();
  }

  Widget _row({required bool isSelected}) => ExcludeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final tab in widget.tabs)
          Expanded(child: widget.itemBuilder(tab, isSelected: isSelected)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final color = context.colors.inverseSurface;
    final count = widget.tabs.length;
    return Listener(
      onPointerDown: (_) => _motion.isLifted = true,
      onPointerUp: (_) => _motion.isLifted = false,
      onPointerCancel: (_) {
        _motion.isLifted = false;
        // The gesture would end as if the finger went up.
        _endSlide(isCanceled: true);
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragStart: (details) => _slideTo(details.localPosition.dx),
        onHorizontalDragUpdate: (details) => _slideTo(details.localPosition.dx),
        onHorizontalDragEnd: (_) => _endSlide(isCanceled: false),
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            // Every tab is drawn twice: with the normal color out of the lens,
            // and with the one of the selected tab inside.
            RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  ClipPath(
                    clipper: _LensClipper(_motion, count, isInside: false),
                    child: _row(isSelected: false),
                  ),
                  CustomPaint(painter: _LensPainter(_motion, count, color)),
                  ClipPath(
                    clipper: _LensClipper(_motion, count, isInside: true),
                    child: AnimatedBuilder(
                      animation: _motion,
                      // The lens makes what is under it a little bigger.
                      builder: (_, child) => Transform.scale(
                        scale: 1 + 0.1 * _motion.lift,
                        alignment: Alignment(
                          count == 1
                              ? 0
                              : ((_motion.position + 0.5) / count) * 2 - 1,
                          0,
                        ),
                        child: child,
                      ),
                      child: _row(isSelected: true),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final tab in widget.tabs)
                  Expanded(
                    child: Pressable.outlined(
                      onTap: () => openTab(context, _current, tab),
                      isSelected: _current.value == tab,
                      semanticLabel: tab.label,
                      radius: 27,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

RRect _lensIn(LensMotion motion, Size size, int count) {
  final rect = motion.rectIn(size, count);
  return RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
}

class _LensClipper extends CustomClipper<Path> {
  final LensMotion motion;
  final int count;
  final bool isInside;
  _LensClipper(this.motion, this.count, {required this.isInside})
    : super(reclip: motion);

  @override
  Path getClip(Size size) {
    final lens = Path()..addRRect(_lensIn(motion, size, count));
    if (isInside) return lens;
    return lens
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(size.height));
  }

  @override
  bool shouldReclip(_LensClipper old) =>
      motion != old.motion || count != old.count || isInside != old.isInside;
}

class _LensPainter extends CustomPainter {
  final LensMotion motion;
  final int count;
  final Color color;
  _LensPainter(this.motion, this.count, this.color) : super(repaint: motion);

  @override
  void paint(Canvas canvas, Size size) {
    if (!motion.isVisible) return;
    final lens = _lensIn(motion, size, count);
    final lift = motion.lift.clamp(0.0, 1.0);
    if (lift > 0) {
      canvas.drawRRect(
        lens.shift(Offset(0, 3 * lift)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.3 * lift)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    // The glass lets a little of the bar through, more in the middle. The text
    // inside has to stay readable.
    canvas.drawRRect(
      lens,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color,
            color.withValues(alpha: 1 - 0.14 * lift),
            color.withValues(alpha: 1 - 0.06 * lift),
          ],
        ).createShader(lens.outerRect),
    );
    if (lift > 0) {
      canvas.drawRRect(
        lens.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white.withValues(alpha: lift),
      );
    }
  }

  @override
  bool shouldRepaint(_LensPainter old) =>
      motion != old.motion || count != old.count || color != old.color;
}
