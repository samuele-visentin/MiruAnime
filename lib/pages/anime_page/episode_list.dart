import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/episode_actions.dart';
import 'package:miru_anime/pages/anime_page/episode_groups.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// The episodes in one or two columns, with all their actions.
class SliverEpisodes extends StatelessWidget {
  final AnimeDetails details;
  final int columns;
  const SliverEpisodes(this.details, {super.key, this.columns = 1});

  SliverGridDelegate _gridOf(BuildContext context, {required bool hasImages}) =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 28,
        mainAxisExtent: _EpisodeLine.heightOf(context, hasImages: hasImages),
      );

  @override
  Widget build(BuildContext context) {
    final episodes = details.episodes;
    return SliverPadding(
      padding: context.sidePadding,
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: episodes.isEmpty
                  ? const Text('Non ci sono episodi')
                  : null,
            ),
          ),
          SliverEpisodeGroups(
            details: details,
            builder: (episodes) => details.isPreparing
                ? _SliverSkeleton(
                    count: episodes.length,
                    grid: _gridOf(context, hasImages: true),
                    itemBuilder: (_) => const _EpisodeLineSkeleton(),
                  )
                : SliverGrid.builder(
                    gridDelegate: _gridOf(
                      context,
                      hasImages: details.showsImages,
                    ),
                    itemCount: episodes.length,
                    itemBuilder: (_, index) =>
                        _EpisodeLine(details, episodes[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The first episodes, while they wait for their titles and images.
class _SliverSkeleton extends StatelessWidget {
  static const _maxCount = 12;

  final int count;
  final SliverGridDelegate grid;
  final WidgetBuilder itemBuilder;
  const _SliverSkeleton({
    required this.count,
    required this.grid,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Skeleton(
      child: GridView.builder(
        shrinkWrap: true,
        primary: false,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: grid,
        itemCount: min(count, _maxCount),
        itemBuilder: (context, _) => itemBuilder(context),
      ),
    ),
  );
}

class _EpisodeLineSkeleton extends StatelessWidget {
  const _EpisodeLineSkeleton();

  @override
  Widget build(BuildContext context) {
    final image = _EpisodeImage.sizeOf(context);
    return Row(
      children: [
        SkeletonBox(width: image.width, height: image.height, radius: 8),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              SkeletonBox(width: 90, height: 14, radius: 4),
              SkeletonBox(width: 150, height: 11, radius: 4),
            ],
          ),
        ),
      ],
    );
  }
}

class _EpisodeLine extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldEpisode episode;
  const _EpisodeLine(this.details, this.episode);

  static const _numberHeight = 20.0;
  static const _titleHeight = 16.0;

  /// Enough for the number and two lines of title, also with a bigger text, and
  /// for the images.
  static double heightOf(BuildContext context, {required bool hasImages}) {
    final text = MediaQuery.textScalerOf(context)
        .scale(_numberHeight + _titleHeight * 2);
    final image = hasImages ? _EpisodeImage.sizeOf(context).height : 0.0;
    return max(text, image) + 16;
  }

  Widget _number(
    BuildContext context, {
    required bool isLast,
    required Color color,
  }) => FittedBox(
    // The whole number is always readable.
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      children: [
        Text(
          'Episodio ${episode.title}',
          maxLines: 1,
          style: context.texts.titleMedium!.copyWith(color: color),
        ),
        if (isLast) ...[
          const SizedBox(width: 6),
          Icon(
            Icons.history_rounded,
            semanticLabel: 'Ultimo visto',
            color: color,
            size: 18,
          ),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final isLast = episode == details.lastWatched;
    final color = isLast ? colors.secondary : colors.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable.outlined(
              onTap: () => details.open(context, episode),
              onLongPress: () => details.showActions(context, episode),
              radius: 8,
              child: SizedBox(
                height: double.infinity,
                child: Row(
                  children: [
                    if (details.showsImages)
                      _EpisodeImage(
                        details.imageOf(episode),
                        onError: () => details.removeImage(episode),
                      )
                    else
                      Icon(Icons.play_arrow_rounded, color: color, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _number(context, isLast: isLast, color: color),
                          if (details.titleOf(episode) case final title?)
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: texts.bodySmall!.copyWith(
                                height: _titleHeight / 13,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AppIconButton(
            icon: EpisodeActions.elsewhereIcon,
            label: EpisodeActions.prefersOutside
                ? 'Guarda l\'episodio ${episode.title} in questa app'
                : 'Apri l\'episodio ${episode.title} con un\'altra app',
            style: AppIconButtonStyle.plain,
            color: colors.onSurfaceVariant,
            onTap: () => details.openElsewhere(context, episode),
          ),
          AppIconButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Commenti dell\'episodio ${episode.title}',
            style: AppIconButtonStyle.plain,
            color: colors.onSurfaceVariant,
            onTap: () => details.openComments(context, episode),
          ),
        ],
      ),
    );
  }
}

/// The image of an episode, that starts it.
class _EpisodeImage extends StatelessWidget {
  static const _minWidth = 92.0;
  static const _maxWidth = 124.0;

  /// Null if there is none: its space stays.
  final String? url;
  final VoidCallback onError;
  const _EpisodeImage(this.url, {required this.onError});

  /// On phones it takes a third of the line, if the text has enough space.
  static Size sizeOf(BuildContext context) {
    final width = FormFactor.of(context).isPhone
        ? (context.sidePadding.deflateSize(MediaQuery.sizeOf(context)).width /
                  3)
              .clamp(_minWidth, _maxWidth)
        : _minWidth;
    return Size(width, width * 9 / 16);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = sizeOf(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        if (url case final url?)
          CoverImage(
            url: url,
            width: size.width,
            height: size.height,
            radius: 8,
            onError: onError,
          )
        else
          Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.75),
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Icon(
              Icons.play_arrow_rounded,
              color: colors.onSurface,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

/// The episodes in a grid, quick to cross with a remote control.
/// Holding the confirmation key shows the other actions.
class SliverEpisodeNumbers extends StatelessWidget {
  final AnimeDetails details;
  const SliverEpisodeNumbers(this.details, {super.key});

  @override
  Widget build(BuildContext context) {
    // The titles need more space than the numbers.
    final (columns, height) = details.isPreparing || details.showsTitles
        ? (4, 104.0)
        : (6, 72.0);
    final grid = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      mainAxisExtent: height,
    );
    return SliverPadding(
      padding: context.sidePadding,
      sliver: SliverEpisodeGroups(
        details: details,
        builder: (episodes) => details.isPreparing
            ? _SliverSkeleton(
                count: episodes.length,
                grid: grid,
                itemBuilder: (_) => SkeletonBox(height: height, radius: 14),
              )
            : SliverGrid.builder(
                gridDelegate: grid,
                itemCount: episodes.length,
                itemBuilder: (_, index) =>
                    _EpisodeNumber(details, episodes[index]),
              ),
      ),
    );
  }
}

class _EpisodeNumber extends StatelessWidget {
  static const _radius = 14.0;

  final AnimeDetails details;
  final AnimeWorldEpisode episode;
  const _EpisodeNumber(this.details, this.episode);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLast = episode == details.lastWatched;
    final color = isLast ? colors.secondary : colors.onSurface;
    return Pressable.outlined(
      onTap: () => details.open(context, episode),
      onLongPress: () => details.showActions(context, episode),
      radius: _radius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(_radius),
              border: Border.all(color: colors.outline),
            ),
          ),
          if (details.imageOf(episode) case final image?) ...[
            CoverImage(
              url: image,
              width: double.infinity,
              height: double.infinity,
              radius: _radius,
              onError: () => details.removeImage(episode),
            ),
            // Keeps the number readable over any image.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                gradient: LinearGradient(
                  colors: [
                    colors.surface.withValues(alpha: 0.9),
                    colors.surface.withValues(alpha: 0.2),
                  ],
                  stops: const [0.4, 1],
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: switch (details.titleOf(episode)) {
              final title? => _titled(context, title, color),
              null => _plain(context, isLast: isLast, color: color),
            },
          ),
        ],
      ),
    );
  }

  Widget _titled(BuildContext context, String title, Color color) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        episode == details.lastWatched
            ? 'Episodio ${episode.title}, ultimo visto'
            : 'Episodio ${episode.title}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.texts.labelMedium!.copyWith(color: color),
      ),
      const SizedBox(height: 2),
      Flexible(
        child: Text(
          title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleMedium!.copyWith(color: color),
        ),
      ),
    ],
  );

  Widget _plain(
    BuildContext context, {
    required bool isLast,
    required Color color,
  }) => FittedBox(
    alignment: Alignment.centerLeft,
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLast ? 'Ultimo visto' : 'Episodio',
          style: context.texts.labelMedium!.copyWith(color: color),
        ),
        Text(
          episode.title,
          style: context.texts.headlineSmall!.copyWith(color: color),
        ),
      ],
    ),
  );
}
