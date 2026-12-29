import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';

/// The logo of the app, in a square of 288 dp.
///
/// The splash screen of the system has only the M, in the center: see
/// `android/app/src/main/res/drawable/launch_logo.xml`, and `LaunchImage` for iOS.
abstract final class LaunchLogo {
  static const size = 288.0;

  /// The color of the splash screen.
  static const background = Color(0xFF120726);

  /// The whole M: in the logo, the A takes the place of the end of its right leg.
  static const mPath =
      'M89.09,100.89L109.24,100.89L124.78,153.15L125.47,153.15L140.89,100.89L161.04,100.89L168.06,125.53L186.10,187.11L162.40,187.11L150.79,138.65L149.29,130.82L134.45,187.11L115.68,187.11L100.72,130.59L100.14,130.59L87.02,187.11L64.00,187.11Z';
  static const mColor = Color(0xFF165EA6);

  /// What moves the M, alone, to the center.
  static const mShift = 18.95;

  static const aPath =
      'M201.67,100.89L224.00,100.89L194.99,187.11L167.14,187.11L151.60,140.83L195.91,119.08ZM171.17,134.96L190.85,134.96L181.41,165.35L180.72,165.35Z';
  static const aColor = Color(0xFFFFFFFF);

  /// Where the A cuts the right leg of the M, from left to right.
  static const cutStart = Offset(150.79, 138.65);
  static const cutEnd = Offset(168.06, 125.53);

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

/// Continues the splash screen of the system when the app starts: the A comes out from
/// under the M, then the logo fades into [child].
///
/// It is short because the user sees it every time the app starts. [child]
/// is there from the first frame, so it loads in the meantime. A touch
/// ends the animation, that is not shown if the user prefers less motion.
class LaunchAnimation extends StatefulWidget {
  static const duration = Duration(milliseconds: 800);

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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Device.waitForSplash();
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

  /// The height of the bar of the system under the app, if it isn't part of it: the
  /// splash screen of the system is in the center of the screen with the bar.
  double get _barHeight {
    final view = View.of(context);
    final height =
        (view.display.size.height - view.physicalSize.height) /
        view.devicePixelRatio;
    // Otherwise the app is in a window.
    return height > 0 && height <= _maxBarHeight ? height : 0;
  }

  static const _maxBarHeight = 64.0;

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
                child: CustomPaint(
                  painter: LaunchPainter(_controller, barHeight: _barHeight),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

@visibleForTesting
class LaunchPainter extends CustomPainter {
  /// The A slides to its place, while the leg of the M over it gets shorter.
  static const _appear = Interval(0.05, 0.62, curve: Curves.easeInOutCubic);

  /// How far the A comes from. There it is all under the M.
  static const _slide = 63.0;

  /// The page appears.
  static const _open = Interval(0.74, 1, curve: Curves.easeInOut);

  static final _m = LaunchLogo.parse(LaunchLogo.mPath);
  static final _a = LaunchLogo.parse(LaunchLogo.aPath);

  final Animation<double> animation;

  /// How much of the screen is under the app.
  final double barHeight;
  LaunchPainter(this.animation, {this.barHeight = 0})
    : super(repaint: animation);

  /// Where the square of the logo is, on a screen of [size].
  @visibleForTesting
  static Offset positionAt(double time, Size size) {
    // At the beginning the M is where the splash screen of the system has it.
    final shift = LaunchLogo.mShift * (1 - _appear.transform(time));
    return size.center(
      Offset(shift - LaunchLogo.size / 2, -LaunchLogo.size / 2),
    );
  }

  /// What is visible of the M: its right leg gets shorter up to the cut of the logo.
  @visibleForTesting
  static Path mAt(double time) {
    final appear = _appear.transform(time);
    if (appear == 0) return _m;
    // Lower than the end of the leg, when the A is still hidden.
    final down = Offset(0, 90 * (1 - appear));
    // Along the cut, longer than the leg is wide.
    final cut = (LaunchLogo.cutEnd - LaunchLogo.cutStart) * 2;
    final removed = Path()
      ..addPolygon([
        LaunchLogo.cutStart + down - cut,
        LaunchLogo.cutEnd + down + cut,
        const Offset(260, 260),
        const Offset(100, 260),
      ], true);
    // The other legs are on the left of this line.
    final rightLeg = Path()
      ..addPolygon(const [
        Offset(149.29, 130.82),
        Offset(190, 100),
        Offset(230, 230),
        Offset(172, 230),
        LaunchLogo.cutStart,
      ], true);
    return Path.combine(
      PathOperation.difference,
      _m,
      Path.combine(PathOperation.intersect, removed, rightLeg),
    );
  }

  /// What is visible of the A, that comes out from under the right leg of the M.
  @visibleForTesting
  static Path aAt(double time) {
    final appear = _appear.transform(time);
    if (appear == 1) return _a;
    // The left side of the leg. What is further is under the rest of the M.
    final right = Path()
      ..addPolygon(const [
        Offset(143.6, 100),
        Offset(149.29, 130.82),
        LaunchLogo.cutStart,
        Offset(162.4, 187.2),
        Offset(300, 187.2),
        Offset(300, 100),
      ], true);
    return Path.combine(
      PathOperation.difference,
      Path.combine(
        PathOperation.intersect,
        _a.shift(Offset(-_slide * (1 - appear), 0)),
        right,
      ),
      mAt(time),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = animation.value;
    final opacity = 1 - _open.transform(time);
    final position = positionAt(time, size + Offset(0, barHeight));
    canvas
      ..drawRect(
        Offset.zero & size,
        Paint()..color = LaunchLogo.background.withValues(alpha: opacity),
      )
      ..translate(position.dx, position.dy)
      ..drawPath(
        mAt(time),
        Paint()..color = LaunchLogo.mColor.withValues(alpha: opacity),
      )
      ..drawPath(
        aAt(time),
        Paint()..color = LaunchLogo.aColor.withValues(alpha: opacity),
      );
  }

  @override
  bool shouldRepaint(LaunchPainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.barHeight != barHeight;
}
