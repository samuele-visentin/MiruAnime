import 'package:material_ui/material_ui.dart';

/// Says when an element is pressed, and where.
class PressNotifier extends ChangeNotifier {
  bool _isPressed = false;
  Offset? _position;

  bool get isPressed => _isPressed;

  /// On the screen, or null if it was pressed with a key.
  Offset? get position => _position;

  void start([Offset? position]) {
    _isPressed = true;
    _position = position;
    notifyListeners();
  }

  void end() {
    if (!_isPressed) return;
    _isPressed = false;
    notifyListeners();
  }
}

/// Gives the [press] of an element to what is drawn inside it.
class PressScope extends InheritedWidget {
  final PressNotifier press;
  const PressScope({super.key, required this.press, required super.child});

  static PressNotifier? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PressScope>()?.press;

  @override
  bool updateShouldNotify(PressScope oldWidget) => press != oldWidget.press;
}

/// The color that fills an element from where it is touched, for as long as it is
/// held. After a quick tap it is seen for a moment.
class PressFill extends StatefulWidget {
  final double radius;
  final Color color;
  const PressFill({super.key, required this.radius, required this.color});

  @override
  State<PressFill> createState() => _PressFillState();
}

class _PressFillState extends State<PressFill> with TickerProviderStateMixin {
  static const _opacity = 0.24;

  /// Slow while the element is held, and quick to complete after a tap.
  static const _holding = Duration(milliseconds: 500);
  static const _completing = Duration(milliseconds: 140);
  static const _fading = Duration(milliseconds: 220);

  PressNotifier? _press;

  /// Null until the first press: most of the elements are never touched.
  AnimationController? _growth;
  AnimationController? _fade;
  Offset? _origin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final press = PressScope.of(context);
    if (press == _press) return;
    _press?.removeListener(_onChanged);
    _press = press?..addListener(_onChanged);
  }

  @override
  void dispose() {
    _press?.removeListener(_onChanged);
    _growth?.dispose();
    _fade?.dispose();
    super.dispose();
  }

  void _onChanged() => _press!.isPressed ? _start() : _end();

  void _start() {
    if (_growth == null) {
      _growth = AnimationController(vsync: this);
      _fade = AnimationController(vsync: this, duration: _fading);
    }
    final position = _press!.position;
    final box = context.findRenderObject() as RenderBox?;
    setState(
      () => _origin = position == null ? null : box?.globalToLocal(position),
    );
    _fade!.value = 0;
    _growth!
      ..value = 0
      ..animateTo(1, duration: _holding, curve: Curves.easeOut);
  }

  Future<void> _end() async {
    final growth = _growth;
    if (growth == null) return;
    // If the element is closed or pressed again, the rest never happens.
    if (growth.value < 1) await growth.animateTo(1, duration: _completing);
    if (mounted && !_press!.isPressed) _fade!.forward();
  }

  @override
  Widget build(BuildContext context) {
    final growth = _growth;
    final fade = _fade;
    if (growth == null || fade == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: CustomPaint(
          painter: _FillPainter(
            growth: growth,
            fade: fade,
            origin: _origin,
            color: widget.color.withValues(alpha: _opacity),
          ),
        ),
      ),
    );
  }
}

class _FillPainter extends CustomPainter {
  final Animation<double> growth;
  final Animation<double> fade;
  final Offset? origin;
  final Color color;

  _FillPainter({
    required this.growth,
    required this.fade,
    required this.origin,
    required this.color,
  }) : super(repaint: Listenable.merge([growth, fade]));

  @override
  void paint(Canvas canvas, Size size) {
    if (fade.value == 1) return;
    final center = origin ?? size.center(Offset.zero);
    // As far as the farthest corner.
    final radius =
        [
              Offset.zero,
              Offset(size.width, 0),
              Offset(0, size.height),
              Offset(size.width, size.height),
            ]
            .map((corner) => (corner - center).distance)
            .reduce((a, b) => a > b ? a : b);
    canvas.drawCircle(
      center,
      radius * growth.value,
      Paint()..color = color.withValues(alpha: color.a * (1 - fade.value)),
    );
  }

  @override
  bool shouldRepaint(_FillPainter oldDelegate) =>
      origin != oldDelegate.origin ||
      color != oldDelegate.color ||
      growth != oldDelegate.growth;
}
