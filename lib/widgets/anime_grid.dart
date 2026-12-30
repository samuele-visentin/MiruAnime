import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/anime_card.dart';

/// A page of anime, with as many columns as they fit.
class AnimeGrid<T extends Anime> extends StatelessWidget {
  static const spacing = 13.0;

  final List<T> anime;
  final ScrollController? controller;

  /// The line above the title of every anime.
  final String? Function(T anime)? episodeOf;

  /// What is over the poster of every anime.
  final Widget Function(T anime)? badgeOf;

  /// Opens the page of the anime if null.
  final void Function(T anime)? onTap;
  final String emptyText;

  const AnimeGrid({
    super.key,
    required this.anime,
    this.controller,
    this.episodeOf,
    this.badgeOf,
    this.onTap,
    this.emptyText = 'Nessun anime',
  });

  static int columnsFor(double width, FormFactor formFactor) =>
      ((width + spacing) / (formFactor.gridPosterWidth + spacing))
          .floor()
          .clamp(2, 12);

  static double cardWidthFor(double width, int columns) =>
      ((width - spacing * (columns - 1)) / columns).floorToDouble();

  @override
  Widget build(BuildContext context) {
    if (anime.isEmpty) {
      return EmptyMessage(emptyText, controller: controller);
    }
    final formFactor = FormFactor.of(context);
    final padding = context.pagePadding;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - padding.horizontal;
        final columns = columnsFor(width, formFactor);
        final cardWidth = cardWidthFor(width, columns);
        // Every row is as high as its longest title needs.
        return ListView.separated(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: padding,
          itemCount: (anime.length / columns).ceil(),
          separatorBuilder: (_, _) => const SizedBox(height: 20),
          itemBuilder: (_, row) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing,
            children: [
              for (final (column, item)
                  in anime.skip(row * columns).take(columns).indexed)
                AnimeCard(
                  anime: item,
                  width: cardWidth,
                  episode: episodeOf?.call(item),
                  badge: badgeOf?.call(item),
                  onTap: switch (onTap) {
                    null => null,
                    final onTap => () => onTap(item),
                  },
                  autofocus: formFactor.isTv && row == 0 && column == 0,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Shown instead of a list without elements.
class EmptyMessage extends StatelessWidget {
  final String text;
  final ScrollController? controller;
  const EmptyMessage(this.text, {super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    // It can be scrolled, so that the page can still be refreshed.
    return ListView(
      controller: controller,
      padding: context.pagePadding,
      children: [
        Text(
          text,
          style: context.texts.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
