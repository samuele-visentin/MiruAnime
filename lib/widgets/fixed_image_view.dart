import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';

/// An image that stays still at the top, while a page scrolls over it.
///
/// The image fades into the color of the page, and the fade moves with the page,
/// so its content is as readable over the image as when it is not scrolled.
class FixedImageView extends StatefulWidget {
  /// It fills its space.
  final Widget image;
  final double imageHeight;

  /// A vertical list, without a background, whose first [imageHeight] pixels are
  /// over the image.
  final Widget child;
  const FixedImageView({
    super.key,
    required this.image,
    required this.imageHeight,
    required this.child,
  });

  @override
  State<FixedImageView> createState() => _FixedImageViewState();
}

class _FixedImageViewState extends State<FixedImageView> {
  final _offset = ValueNotifier(0.0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _update(ScrollMetrics metrics) {
    // The lists inside the page that go sideways don't move it.
    if (metrics.axis == Axis.vertical) {
      // Further than this the image is all covered.
      _offset.value = min(metrics.pixels, widget.imageHeight);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder(
          valueListenable: _offset,
          builder: (context, offset, image) =>
              _background(context, offset, image!),
          child: widget.image,
        ),
        NotificationListener<ScrollMetricsNotification>(
          // The position that is restored when the page is opened again.
          onNotification: (notification) => _update(notification.metrics),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) => _update(notification.metrics),
            child: widget.child,
          ),
        ),
      ],
    );
  }

  Widget _background(BuildContext context, double offset, Widget image) {
    final height = widget.imageHeight;
    final color = context.colors.surface;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          // On iOS the page can be pulled down: the image grows with it.
          height: height + max(0, -offset),
          child: Visibility(
            visible: offset < height,
            maintainState: true,
            child: image,
          ),
        ),
        Positioned(
          top: -offset,
          left: 0,
          right: 0,
          // Under the fade there is the color of the page, that covers the image.
          height: height * 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0),
                  color.withValues(alpha: 0.75),
                  color,
                ],
                stops: const [0.15, 0.35, 0.48],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
