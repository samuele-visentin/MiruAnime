import 'dart:math';

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Moves the lens that shows the selected tab.
///
/// The target can change at any time, also at every frame: the lens keeps its
/// speed, so that it never jumps.
class LensMotion extends ChangeNotifier {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  /// Where the lens is: 0 is the first tab, 1 the second one.
  final _position = _Spring(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 520, ratio: 0.78),
  );

  /// From 0, when the lens lies on the bar, to 1, when a finger lifts it.
  final _lift = _Spring(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 0.7),
  );

  /// From 0, when no tab is selected, to 1.
  final _size = _Spring(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 1),
  );

  /// Whether the lens goes to its place at once, without moving.
  bool isStill = false;

  /// Whether the lens is a drop of glass, or else a shape that never changes.
  bool isLiquid = true;

  LensMotion(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
  }

  double get position => _position.value;
  double get lift => _lift.value.clamp(0, 1.2);
  bool get isVisible => _size.value > 0.01;

  void moveTo(double position) {
    // A lens that nobody sees appears in the right place.
    if (!isVisible) _position.jumpTo(position);
    _position.target = position;
    _size.target = 1;
    _start();
  }

  void hide() {
    _size.target = 0;
    _start();
  }

  set isLifted(bool isLifted) {
    _lift.target = isLifted && isLiquid && !isStill ? 1 : 0;
    _start();
  }

  /// The lens in a row of [count] tabs. It gets longer and thinner with speed.
  Rect rectIn(Size size, int count) {
    final tabWidth = size.width / count;
    final stretch = isLiquid
        ? min(_position.velocity.abs() * 0.018, 0.22)
        : 0.0;
    final scale = max(_size.value, 0.0);
    return Rect.fromCenter(
      center: Offset((position + 0.5) * tabWidth, size.height / 2),
      width: tabWidth * (1 + 0.14 * lift) * (1 + stretch) * scale,
      height: size.height * (1 + 0.28 * lift) * (1 - stretch / 2) * scale,
    );
  }

  Iterable<_Spring> get _springs => [_position, _lift, _size];

  void _start() {
    if (isStill) {
      for (final spring in _springs) {
        spring.jumpTo(spring.target);
      }
      _ticker.stop();
      notifyListeners();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final seconds =
        (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    for (final spring in _springs) {
      spring.advance(seconds);
    }
    if (_springs.every((spring) => spring.isAtRest)) _ticker.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class _Spring {
  static const _tolerance = 0.002;

  final SpringDescription _description;
  double value = 0;
  double velocity = 0;
  double target = 0;
  _Spring(this._description);

  bool get isAtRest => value == target && velocity == 0;

  void jumpTo(double position) {
    value = target = position;
    velocity = 0;
  }

  void advance(double seconds) {
    if (isAtRest) return;
    final simulation = SpringSimulation(_description, value, target, velocity);
    value = simulation.x(seconds);
    velocity = simulation.dx(seconds);
    if ((value - target).abs() < _tolerance && velocity.abs() < _tolerance) {
      jumpTo(target);
    }
  }
}
