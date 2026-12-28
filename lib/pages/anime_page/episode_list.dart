import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/episode_actions.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// The button to change server, hidden if there is nothing to choose.
class ServerButton extends StatelessWidget {
  final AnimeDetails details;
  const ServerButton(this.details, {super.key});

  @override
  Widget build(BuildContext context) {
    final server = details.server;
    if (server == null) return const SizedBox.shrink();
    return AppButton(
      label: 'Server: ${server.name.label}',
      icon: Icons.dns_outlined,
      onTap: details.servers.length > 1
          ? () => details.chooseServer(context)
          : null,
    );
  }
}

/// The episodes in one or two columns, with all their actions.
class SliverEpisodes extends StatelessWidget {
  final AnimeDetails details;
  final int columns;
  const SliverEpisodes(this.details, {super.key, this.columns = 1});

  @override
  Widget build(BuildContext context) {
    final episodes = details.episodes;
    return SliverPadding(
      padding: context.sidePadding,
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: episodes.isEmpty
                    ? const Text('Non ci sono episodi')
                    : ServerButton(details),
              ),
            ),
          ),
          SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 28,
              mainAxisExtent: 68,
            ),
            itemCount: episodes.length,
            itemBuilder: (_, index) => _EpisodeLine(details, episodes[index]),
          ),
        ],
      ),
    );
  }
}

class _EpisodeLine extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldEpisode episode;
  const _EpisodeLine(this.details, this.episode);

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
              onTap: () => details.play(context, episode),
              onLongPress: () => details.showActions(context, episode),
              radius: 8,
              child: SizedBox(
                height: double.infinity,
                child: Row(
                  children: [
                    if (details.imageOf(episode) case final image?)
                      _EpisodeImage(
                        image,
                        onError: () => details.removeImage(episode),
                      )
                    else
                      Icon(Icons.play_arrow_rounded, color: color, size: 22),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Episodio ${episode.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.titleMedium!.copyWith(color: color),
                      ),
                    ),
                    if (isLast) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Ultimo visto',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: texts.labelMedium!.copyWith(color: color),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          AppIconButton(
            icon: Icons.open_in_new_rounded,
            label: 'Apri l\'episodio ${episode.title} con un\'altra app',
            style: AppIconButtonStyle.plain,
            color: colors.onSurfaceVariant,
            onTap: () => details.playOutside(episode),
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
  static const _width = 92.0;
  static const _height = 52.0;

  final String url;
  final VoidCallback onError;
  const _EpisodeImage(this.url, {required this.onError});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      alignment: Alignment.center,
      children: [
        CoverImage(
          url: url,
          width: _width,
          height: _height,
          radius: 8,
          onError: onError,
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

/// The episodes in a grid of numbers, quick to cross with a remote control.
/// Holding the confirmation key shows the other actions.
class SliverEpisodeNumbers extends StatelessWidget {
  final AnimeDetails details;
  const SliverEpisodeNumbers(this.details, {super.key});

  @override
  Widget build(BuildContext context) {
    final episodes = details.episodes;
    return SliverPadding(
      padding: context.sidePadding,
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 6,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: 72,
        ),
        itemCount: episodes.length,
        itemBuilder: (_, index) => _EpisodeNumber(details, episodes[index]),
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
    final texts = context.texts;
    final isLast = episode == details.lastWatched;
    final color = isLast ? colors.secondary : colors.onSurface;
    return Pressable.outlined(
      onTap: () => details.play(context, episode),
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
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isLast ? 'Ultimo visto' : 'Episodio',
                    style: texts.labelMedium!.copyWith(color: color),
                  ),
                  Text(
                    episode.title,
                    style: texts.headlineSmall!.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
