import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/utils/platform.dart';
import 'package:miru_anime/widgets/lens_motion.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// Tabs of the same width, that can be changed also by sliding a finger over
/// them: a lens follows the finger, and stops on the nearest tab.
///
/// On iOS the lens looks like a drop of glass. It is only a light shape, without
/// a blur of its own, because it is drawn again at every frame.
class SlidingTabs extends StatefulWidget {
  final int count;

  /// Null if the current tab isn't here.
  final int? selected;
  final ValueChanged<int> onSelected;
  final String Function(int index) labelOf;
  final Widget Function(int index, {required bool isSelected}) itemBuilder;

  /// The one of the lens. If it is null, its sides are round.
  final double? radius;

  /// Whether the current tab takes the focus.
  final bool autofocus;

  const SlidingTabs({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    required this.itemBuilder,
    this.radius,
    this.autofocus = false,
  });

  @override
  State<SlidingTabs> createState() => _SlidingTabsState();
}

class _SlidingTabsState extends State<SlidingTabs>
    with SingleTickerProviderStateMixin {
  /// How far the lens goes out of the first and the last tab.
  static const _overshoot = 0.08;

  late final _motion = LensMotion(this);

  /// The tab under the finger that slides, if any.
  int? _hovered;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion
      ..isLiquid = context.isIOS
      ..isStill =
          MediaQuery.disableAnimationsOf(context) ||
          View.of(context)
              .platformDispatcher
              .accessibilityFeatures
              .reduceMotion;
    if (_hovered == null) _rest();
  }

  @override
  void didUpdateWidget(SlidingTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hovered == null) _rest();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// The lens goes to the current tab, or disappears if it isn't here.
  void _rest() {
    final selected = widget.selected;
    selected == null ? _motion.hide() : _motion.moveTo(selected.toDouble());
  }

  void _slideTo(double x) {
    final last = widget.count - 1;
    final position = x / context.size!.width * widget.count - 0.5;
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
    // If it changes, the lens goes to the new tab when the widget is updated.
    if (!isCanceled && hovered != widget.selected) widget.onSelected(hovered);
    _rest();
  }

  Widget _row({required bool isSelected}) => ExcludeSemantics(
    child: Row(
      children: [
        for (var i = 0; i < widget.count; i++)
          Expanded(child: widget.itemBuilder(i, isSelected: isSelected)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final color = context.colors.inverseSurface;
    final count = widget.count;
    final shape = _LensShape(_motion, count, widget.radius);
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
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            // Every tab is drawn twice: with the normal color out of the lens,
            // and with the one of the selected tab inside.
            RepaintBoundary(
              child: Stack(
                fit: StackFit.passthrough,
                clipBehavior: Clip.none,
                children: [
                  ClipPath(
                    clipper: _LensClipper(shape, isInside: false),
                    child: _row(isSelected: false),
                  ),
                  Positioned.fill(
                    child: CustomPaint(painter: _LensPainter(shape, color)),
                  ),
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _LensClipper(shape, isInside: true),
                      child: AnimatedBuilder(
                        animation: _motion,
                        // The lens makes what is under it a little bigger.
                        builder: (_, child) => Transform.scale(
                          scale: 1 + 0.1 * _motion.lift,
                          alignment: Alignment(
                            (_motion.position + 0.5) / count * 2 - 1,
                            0,
                          ),
                          child: child,
                        ),
                        child: _row(isSelected: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: Pressable.outlined(
                        onTap: () => widget.onSelected(i),
                        isSelected: i == widget.selected,
                        autofocus: widget.autofocus && i == widget.selected,
                        semanticLabel: widget.labelOf(i),
                        radius: widget.radius ?? 27,
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@immutable
class _LensShape {
  final LensMotion motion;
  final int count;
  final double? radius;
  const _LensShape(this.motion, this.count, this.radius);

  RRect of(Size size) {
    final rect = motion.rectIn(size, count);
    return RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius ?? rect.height / 2),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _LensShape &&
      other.motion == motion &&
      other.count == count &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(motion, count, radius);
}

class _LensClipper extends CustomClipper<Path> {
  final _LensShape shape;
  final bool isInside;
  _LensClipper(this.shape, {required this.isInside})
    : super(reclip: shape.motion);

  @override
  Path getClip(Size size) {
    final lens = Path()..addRRect(shape.of(size));
    if (isInside) return lens;
    return lens
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(size.height));
  }

  @override
  bool shouldReclip(_LensClipper old) =>
      shape != old.shape || isInside != old.isInside;
}

class _LensPainter extends CustomPainter {
  final _LensShape shape;
  final Color color;
  _LensPainter(this.shape, this.color) : super(repaint: shape.motion);

  @override
  void paint(Canvas canvas, Size size) {
    final motion = shape.motion;
    if (!motion.isVisible) return;
    final lens = shape.of(size);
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
      shape != old.shape || color != old.color;
}
