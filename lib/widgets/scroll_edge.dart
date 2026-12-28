import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';

/// Tells [builder] whether the vertical list inside it has been scrolled.
class ScrolledUnder extends StatefulWidget {
  /// The distance after which the list counts as scrolled.
  final double threshold;
  final Widget Function(BuildContext context, bool isScrolled) builder;
  const ScrolledUnder({super.key, this.threshold = 0, required this.builder});

  @override
  State<ScrolledUnder> createState() => _ScrolledUnderState();
}

class _ScrolledUnderState extends State<ScrolledUnder> {
  var _isScrolled = false;

  bool _update(ScrollMetrics metrics) {
    // The lists inside the page that go sideways don't move it.
    if (metrics.axis == Axis.vertical) {
      final isScrolled = metrics.extentBefore > widget.threshold;
      if (isScrolled != _isScrolled) setState(() => _isScrolled = isScrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        // A list with new content, that may not be scrolled any more.
        onNotification: (notification) => _update(notification.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) => _update(notification.metrics),
          child: widget.builder(context, _isScrolled),
        ),
      );
}

/// Where the content of a page disappears under the bar at the top.
///
/// It follows the guidelines of each system. With Material 3 the bar has the color
/// of the page, and takes another one when the content is under it. On iOS
/// the bar keeps its color, and the content is blurred at its edge (the soft
/// "scroll edge effect"). In both, the content fades instead of being cut.
///
/// There is no fade on television: the element with the focus can be right at
/// the edge, and has to be all visible.
class ScrollEdge extends StatelessWidget {
  static const duration = Duration(milliseconds: 200);

  final bool isVisible;

  /// The color of what is above.
  final Color color;
  const ScrollEdge({super.key, required this.isVisible, required this.color});

  static bool _isCupertino(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.iOS;

  /// The color of a bar with a title.
  static Color barColor(BuildContext context, {required bool isScrolled}) =>
      isScrolled && !_isCupertino(context)
      ? context.colors.surfaceContainerLow
      : context.colors.surface;

  @override
  Widget build(BuildContext context) {
    if (FormFactor.of(context).isTv) return const SizedBox.shrink();
    final isCupertino = _isCupertino(context);
    final height = isCupertino ? 32.0 : 28.0;
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: AnimatedSwitcher(
          duration: duration,
          child: !isVisible
              ? const SizedBox.expand()
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isCupertino) ...[
                      // Stronger near the bar.
                      _blur(height, 1.5),
                      _blur(height / 2, 3),
                    ],
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            color,
                            color.withValues(alpha: 0.6),
                            color.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.4, 1],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  static Widget _blur(double height, double sigma) => Align(
    alignment: Alignment.topCenter,
    child: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: SizedBox(height: height, width: double.infinity),
      ),
    ),
  );
}

/// Keeps the status bar readable on the pages without a title at the top.
class StatusBarEdge extends StatelessWidget {
  /// See [ScrolledUnder.threshold].
  final double threshold;
  final Widget child;
  const StatusBarEdge({super.key, this.threshold = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.surface;
    final height = MediaQuery.paddingOf(context).top;
    return ScrolledUnder(
      threshold: threshold,
      builder: (context, isScrolled) => Stack(
        children: [
          child,
          if (height > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  IgnorePointer(
                    child: AnimatedContainer(
                      duration: ScrollEdge.duration,
                      height: height,
                      color: color.withValues(alpha: isScrolled ? 1 : 0),
                    ),
                  ),
                  ScrollEdge(isVisible: isScrolled, color: color),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
