import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:miru_anime/layout/form_factor.dart';

/// Elements of the same width that scroll horizontally.
///
/// The width is adapted to the screen, so that the last visible element is always
/// cut by the edge: in this way the user knows that there are others.
class HorizontalStrip extends StatelessWidget {
  final int count;

  /// The width wanted for the elements. The real one is close to it, or the same if
  /// there is nothing to scroll.
  final double itemWidth;
  final double spacing;

  /// How much of the element at the edge is visible.
  final double peek;
  final double topPadding;
  final double bottomPadding;

  /// Whether all the elements are as high as the highest.
  final bool hasSameHeight;
  final Widget Function(int index, double width) itemBuilder;

  const HorizontalStrip({
    super.key,
    required this.count,
    required this.itemWidth,
    required this.itemBuilder,
    this.spacing = 12,
    this.peek = 0.35,
    this.topPadding = 8,
    this.bottomPadding = 8,
    this.hasSameHeight = false,
  });

  /// The width of [count] elements in a page that has [available] space, from the
  /// first element to the edge of the screen, of which [margin] is at the end.
  static double widthFor({
    required int count,
    required double itemWidth,
    required double spacing,
    required double peek,
    required double available,
    required double margin,
  }) {
    final everything = count * (itemWidth + spacing) - spacing;
    if (everything <= available - margin) return itemWidth;
    final whole = max(
      1,
      ((available - peek * itemWidth) / (itemWidth + spacing)).round(),
    );
    // With an element more than those that are whole, none would be cut.
    final visible = min(whole, count - 1);
    return visible == 0
        ? available - margin
        : (available - visible * spacing) / (visible + peek);
  }

  @override
  Widget build(BuildContext context) {
    final padding = context.sidePadding;
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = widthFor(
          count: count,
          itemWidth: itemWidth,
          spacing: spacing,
          peek: peek,
          available: constraints.maxWidth - padding.left,
          margin: padding.right,
        );
        final row = Row(
          crossAxisAlignment: hasSameHeight
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          spacing: spacing,
          children: [for (var i = 0; i < count; i++) itemBuilder(i, width)],
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: padding.copyWith(top: topPadding, bottom: bottomPadding),
          child: hasSameHeight ? IntrinsicHeight(child: row) : row,
        );
      },
    );
  }
}
