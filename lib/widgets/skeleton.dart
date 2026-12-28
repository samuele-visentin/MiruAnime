import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/horizontal_strip.dart';
import 'package:shimmer/shimmer.dart';

/// Makes the [SkeletonBox]es inside [child] shine while the content loads.
class Skeleton extends StatelessWidget {
  final Widget child;
  const Skeleton({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Caricamento',
      child: Shimmer(
        // The band of light is vertical. If it were tilted, as in
        // Shimmer.fromColors, on high screens it would still be visible when the
        // animation starts over.
        gradient: LinearGradient(
          colors: [
            colors.surfaceContainerLow,
            colors.outlineVariant,
            colors.surfaceContainerLow,
          ],
          stops: const [0.35, 0.5, 0.65],
        ),
        // The content isn't there yet: there is nothing to scroll.
        child: IgnorePointer(child: ExcludeFocus(child: child)),
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Colors.black,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Takes the place of an [AnimeCard].
class AnimeCardSkeleton extends StatelessWidget {
  final double width;
  const AnimeCardSkeleton({super.key, required this.width});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SkeletonBox(width: width, height: width * AnimeCard.posterRatio),
      const SizedBox(height: 12),
      SkeletonBox(width: width * 0.85, height: 12, radius: 4),
      const SizedBox(height: 6),
      SkeletonBox(width: width * 0.55, height: 12, radius: 4),
    ],
  );
}

/// Takes the place of a titled row of anime.
class AnimeRowSkeleton extends StatelessWidget {
  const AnimeRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: context.sidePadding.copyWith(top: 14, bottom: 6),
          child: const SkeletonBox(width: 180, height: 20, radius: 6),
        ),
        HorizontalStrip(
          count: 12,
          itemWidth: formFactor.posterWidth,
          spacing: formFactor.isPhone ? 12 : 18,
          bottomPadding: 0,
          itemBuilder: (_, width) => AnimeCardSkeleton(width: width),
        ),
      ],
    );
  }
}

/// Shown while an [AnimeGrid] loads.
class AnimeGridSkeleton extends StatelessWidget {
  const AnimeGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    final padding = context.pagePadding;
    return Skeleton(
      child: LayoutBuilder(
        builder: (_, constraints) {
          final width = constraints.maxWidth - padding.horizontal;
          final columns = AnimeGrid.columnsFor(width, formFactor);
          final cardWidth = AnimeGrid.cardWidthFor(width, columns);
          return ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            padding: padding,
            itemCount: 6,
            separatorBuilder: (_, _) => const SizedBox(height: 20),
            itemBuilder: (_, _) => Row(
              spacing: AnimeGrid.spacing,
              children: [
                for (var i = 0; i < columns; i++)
                  AnimeCardSkeleton(width: cardWidth),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Shown while a list of elements of the given height loads.
class ListSkeleton extends StatelessWidget {
  final double itemHeight;
  const ListSkeleton({super.key, required this.itemHeight});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: context.pagePadding,
      itemCount: 10,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => SkeletonBox(height: itemHeight, radius: 16),
    ),
  );
}
