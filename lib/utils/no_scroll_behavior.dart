import 'package:material_ui/material_ui.dart';

/// Every list bounces when it is pulled past its start or its end, on all the
/// systems, and nothing is drawn at the edges.
class NoScrollBehavior extends ScrollBehavior {
  /// Tells whether other elements can still arrive at the end of the vertical
  /// lists: until then they stop there without a bounce.
  final bool Function()? hasMore;

  const NoScrollBehavior({this.hasMore});

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => BounceScrollPhysics(
    hasMore: hasMore,
    parent: const RangeMaintainingScrollPhysics(),
  );

  @override
  bool shouldNotify(NoScrollBehavior oldDelegate) =>
      hasMore != oldDelegate.hasMore;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

class BounceScrollPhysics extends BouncingScrollPhysics {
  /// See [NoScrollBehavior.hasMore].
  final bool Function()? hasMore;

  const BounceScrollPhysics({this.hasMore, super.parent});

  @override
  BounceScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      BounceScrollPhysics(hasMore: hasMore, parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final end = position.maxScrollExtent;
    final isPastEnd = value > end && value > position.pixels;
    if (isPastEnd &&
        position.axis == Axis.vertical &&
        (hasMore?.call() ?? false)) {
      return value - (position.pixels > end ? position.pixels : end);
    }
    return super.applyBoundaryConditions(position, value);
  }
}
