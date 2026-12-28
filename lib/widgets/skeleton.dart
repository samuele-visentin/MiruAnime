import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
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
      child: Shimmer.fromColors(
        baseColor: colors.surfaceContainerLow,
        highlightColor: colors.outlineVariant,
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

/// Shown while an [AnimeGrid] loads.
class AnimeGridSkeleton extends StatelessWidget {
  const AnimeGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    final padding = context.pagePadding;
    return Skeleton(
      child: LayoutBuilder(
        builder: (_, constraints) => GridView.count(
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          crossAxisCount: AnimeGrid.columnsFor(
            constraints.maxWidth - padding.horizontal,
            formFactor,
          ),
          childAspectRatio: 1 / 1.42,
          mainAxisSpacing: 44,
          crossAxisSpacing: 13,
          children: List.filled(18, const SkeletonBox(height: 1)),
        ),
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
