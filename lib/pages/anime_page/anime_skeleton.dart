import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// Shown while the page of an anime loads, with its parts in the same places.
class AnimePageSkeleton extends StatelessWidget {
  const AnimePageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Skeleton(
        child: switch (FormFactor.of(context)) {
          FormFactor.phone => _phone(context),
          FormFactor.tablet => _tablet(context),
          FormFactor.tv => _tv(context),
        },
      ),
      Padding(padding: context.pagePadding, child: const PageBackButton()),
    ],
  );

  static const _title = Column(
    spacing: 10,
    children: [
      SkeletonBox(width: 180, height: 22, radius: 6),
      SkeletonBox(width: 120, height: 14, radius: 4),
    ],
  );

  static const _button = SkeletonBox(
    width: double.infinity,
    height: AppButton.height,
    radius: 14,
  );

  static Widget _poster(double width) => SkeletonBox(
    width: width,
    height: width * AnimeCard.posterRatio,
    radius: 14,
  );

  static Widget _list(EdgeInsets padding, List<Widget> children) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: padding,
    children: children,
  );

  /// How many rows fit in about two thirds of the screen, under what is [above].
  static int _rowsIn(
    BuildContext context, {
    double above = 0,
    required double height,
  }) {
    final space = MediaQuery.sizeOf(context).height * 2 / 3 - above;
    return max(1, (space / height).round());
  }

  static const _tabsHeight = 54.0;

  /// The height of an episode, with the space above it.
  static const _episodeHeight = 68.0;

  /// The tabs and the first episodes.
  static List<Widget> _episodes(int count) => [
    const SkeletonBox(height: _tabsHeight, radius: 16),
    for (var i = 0; i < count; i++)
      const Padding(
        padding: EdgeInsets.only(top: 14),
        child: SkeletonBox(height: _episodeHeight - 14),
      ),
  ];

  Widget _phone(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 98;
    const header = 112 * AnimeCard.posterRatio + 40 + AppButton.height;
    return _list(context.sidePadding.copyWith(top: top), [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 16,
        children: [
          _poster(112),
          const Expanded(child: _title),
        ],
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: _button,
      ),
      ..._episodes(
        _rowsIn(
          context,
          above: top + header + _tabsHeight,
          height: _episodeHeight,
        ),
      ),
    ]);
  }

  Widget _tablet(BuildContext context) {
    final padding = context.pagePadding;
    return LayoutBuilder(
      builder: (_, constraints) => Row(
        children: [
          SizedBox(
            width: constraints.maxWidth > 900 ? 340 : 270,
            child: _list(padding.copyWith(top: padding.top + 62, right: 0), [
              Center(child: _poster(210)),
              const SizedBox(height: 18),
              _title,
              const SizedBox(height: 18),
              _button,
            ]),
          ),
          Expanded(
            child: _list(
              padding,
              _episodes(
                _rowsIn(
                  context,
                  above: padding.top + _tabsHeight,
                  height: _episodeHeight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tv(BuildContext context) {
    final padding = context.pagePadding;
    const header = 132 * AnimeCard.posterRatio + 40;
    final rows = _rowsIn(context, above: padding.top + header, height: 86);
    return _list(padding, [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 24,
        children: [
          _poster(132),
          const Expanded(
            child: Align(alignment: Alignment.bottomLeft, child: _title),
          ),
        ],
      ),
      const SizedBox(height: 40),
      for (var row = 0; row < rows; row++)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            spacing: 14,
            children: [
              for (var i = 0; i < 6; i++)
                const Expanded(child: SkeletonBox(height: 72, radius: 14)),
            ],
          ),
        ),
    ]);
  }
}
