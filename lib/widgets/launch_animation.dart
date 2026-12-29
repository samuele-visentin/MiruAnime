import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The logo of the splash screen, in the 288 dp square of
/// `android/app/src/main/res/drawable/launch_logo.xml`. The one of iOS has the same
/// size and position.
abstract final class LaunchLogo {
  static const size = 288.0;

  /// The color of the splash screen.
  static const background = Color(0xFF120726);

  static const mColor = Color(0xFF165EA6);
  static const mPath =
      'M89.09,100.89L109.24,100.89L124.78,153.15L125.47,153.15L140.89,100.89L161.04,100.89L168.06,125.53L150.79,138.65L149.29,130.82L134.45,187.11L115.68,187.11L100.72,130.59L100.14,130.59L87.02,187.11L64.00,187.11Z';

  static const aColor = Color(0xFFFFFFFF);
  static const aPath = '$_aOutline$windowPath';
  static const _aOutline =
      'M201.67,100.89L224.00,100.89L194.99,187.11L167.14,187.11L151.60,140.83L195.91,119.08Z';

  /// The triangle inside the A.
  static const windowPath =
      'M171.17,134.96L190.85,134.96L181.41,165.35L180.72,165.35Z';

  /// The biggest circle inside the triangle.
  static const windowCenter = Offset(181.03, 142.1);
  static const windowRadius = 7.0;

  /// Reads a path made only of straight lines.
  static Path parse(String data) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final match in RegExp(
      r'([MLZ])(?:([\d.]+),([\d.]+))?',
    ).allMatches(data)) {
      if (match[1] == 'Z') {
        path.close();
        continue;
      }
      final (x, y) = (double.parse(match[2]!), double.parse(match[3]!));
      match[1] == 'M' ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path;
  }
}

/// Continues the splash screen of the system when the app starts: the triangle in the
/// logo turns into a play symbol, and opens on [child].
///
/// [child] is there from the first frame, so it loads in the meantime. A touch
/// ends the animation, that is not shown if the user prefers less motion.
class LaunchAnimation extends StatefulWidget {
  static const duration = Duration(milliseconds: 1500);

  final Widget child;
  const LaunchAnimation({super.key, required this.child});

  @override
  State<LaunchAnimation> createState() => _LaunchAnimationState();
}

class _LaunchAnimationState extends State<LaunchAnimation>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(
        vsync: this,
        duration: LaunchAnimation.duration,
        // The user's preference is checked below.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status.isCompleted) _end();
      });
  var _isOver = false;

  @override
  void initState() {
    super.initState();
    // The first frame is the slowest: the animation would lose its beginning.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isOver) _controller.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _isOver = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _end() {
    if (!_isOver) setState(() => _isOver = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_isOver)
          ExcludeSemantics(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerUp: (_) => _end(),
              child: RepaintBoundary(
                child: CustomPaint(painter: LaunchPainter(_controller)),
              ),
            ),
          ),
      ],
    );
  }
}

@visibleForTesting
class LaunchPainter extends CustomPainter {
  /// The logo gets a little smaller before it comes closer.
  static const _recoil = Interval(0.05, 0.32, curve: Curves.easeInOut);
  static const _recoilScale = 0.88;

  static const _move = Interval(0.26, 0.75, curve: Curves.easeInOutCubic);
  static const _zoom = Interval(0.3, 1, curve: Curves.easeInQuad);

  /// The letters turn into strips of light.
  static const _light = Interval(0.2, 0.55, curve: Curves.easeOut);

  /// The page appears in the triangle.
  static const _open = Interval(0.34, 0.55, curve: Curves.easeOut);

  static final _m = LaunchLogo.parse(LaunchLogo.mPath);
  static final _a = LaunchLogo.parse(LaunchLogo.aPath);
  static final _window = LaunchLogo.parse(LaunchLogo.windowPath);

  static const _strips = [
    Color(0xFF165EA6),
    Color(0xFF4FC3FF),
    Color(0xFF3B1F8F),
    Color(0xFFFF007F),
    Color(0xFF6A2BD9),
    Color(0xFFFF6EB4),
    Color(0xFF1B0B45),
    Color(0xFF8E5BFF),
    Color(0xFFC2006B),
    Color(0xFF2A7FD4),
    Color(0xFF240F55),
    Color(0xFFFF3D9A),
  ];

  final Animation<double> animation;
  LaunchPainter(this.animation) : super(repaint: animation);

  /// From the coordinates of the logo to those of a screen of [size].
  @visibleForTesting
  static Matrix4 transformAt(double time, Size size) {
    final move = _move.transform(time);
    final center = size.center(Offset.zero);
    // At the beginning the logo is where the splash screen of the system has it.
    final start =
        center +
        (LaunchLogo.windowCenter -
            const Offset(LaunchLogo.size / 2, LaunchLogo.size / 2));
    final position = Offset.lerp(start, center, move)!;
    // At the end the triangle is bigger than the screen.
    final last = size.longestSide == 0
        ? 1.0
        : center.distance / LaunchLogo.windowRadius * 1.02;
    final recoil = ui.lerpDouble(1, _recoilScale, _recoil.transform(time))!;
    // Each instant the logo grows by the same proportion, as if it came closer.
    final zoom = pow(last / _recoilScale, _zoom.transform(time)).toDouble();
    return Matrix4.translationValues(position.dx, position.dy, 0)
      // The triangle points down in the logo, and to the right in a play symbol.
      ..rotateZ(-pi / 2 * move)
      ..scaleByDouble(recoil * zoom, recoil * zoom, 1, 1)
      ..translateByDouble(
        -LaunchLogo.windowCenter.dx,
        -LaunchLogo.windowCenter.dy,
        0,
        1,
      );
  }

  /// Where the page is visible.
  @visibleForTesting
  static Path windowAt(double time, Size size) =>
      _window.transform(transformAt(time, size).storage);

  @override
  void paint(Canvas canvas, Size size) {
    final time = animation.value;
    final transform = transformAt(time, size);
    final window = windowAt(time, size);
    final open = _open.transform(time);
    final background = Paint()..color = LaunchLogo.background;

    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addPath(window, Offset.zero),
      background,
    );
    if (open < 1) {
      canvas.drawPath(
        window,
        Paint()..color = LaunchLogo.background.withValues(alpha: 1 - open),
      );
    }

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..transform(transform.storage);
    final light = _light.transform(time);
    for (final (path, color) in [
      (_m, LaunchLogo.mColor),
      (_a, LaunchLogo.aColor),
    ]) {
      canvas.drawPath(path, Paint()..color = color);
      if (light > 0) canvas.drawPath(path, _lightPaint(time, light));
    }
    canvas.restore();
  }

  /// Thin strips along the letters, that flow while the logo comes closer.
  static Paint _lightPaint(double time, double opacity) {
    const width = 26.0;
    final x = 60 + time * 40;
    return Paint()
      // Only the alpha of this color counts.
      ..color = Colors.black.withValues(alpha: opacity)
      ..shader = ui.Gradient.linear(
        Offset(x, 100),
        // A little inclined, like the letters.
        Offset(x + width, 100 + width * 0.33),
        _strips,
        [for (var i = 0; i < _strips.length; i++) i / (_strips.length - 1)],
        TileMode.mirror,
      );
  }

  @override
  bool shouldRepaint(LaunchPainter oldDelegate) =>
      oldDelegate.animation != animation;
}
