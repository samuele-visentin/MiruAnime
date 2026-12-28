import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/globals/external_player.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/comments.dart';
import 'package:miru_anime/pages/video_player/video_player.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

/// What the user can do with an episode.
extension EpisodeActions on AnimeDetails {
  /// Plays [episode] in the app, or in the external one if the server allows
  /// only that.
  void play(BuildContext context, AnimeWorldEpisode episode) {
    final server = this.server!.name;
    if (server == ServerName.youtube) {
      playOutside(episode);
      return;
    }
    openPage(
      context,
      AppVideoPlayer(
        episode: episode,
        nameServer: server,
        animeName: anime!.title,
        startAt: positionOf(episode),
        onProgress: (position, duration) =>
            saveProgress(episode, position, duration),
      ),
    );
    markWatched(episode);
  }

  Future<void> playOutside(AnimeWorldEpisode episode) async {
    try {
      final video = await AnimeWorldScraper().getUrlVideo(
        episode,
        server!.name,
      );
      await openWithPlayer(video, CustomPlayer.player);
    } catch (e) {
      Fluttertoast.showToast(msg: 'Errore: $e', toastLength: Toast.LENGTH_LONG);
      return;
    }
    markWatched(episode);
  }

  void openComments(BuildContext context, AnimeWorldEpisode episode) =>
      openPage(
        context,
        AppPage(
          title: 'Commenti',
          subtitle: 'Episodio ${episode.title}',
          builder: (context) => CustomScrollView(
            slivers: [SliverComments(load: () => comments(episode))],
          ),
        ),
      );

  /// The actions that don't fit in a tile.
  void showActions(BuildContext context, AnimeWorldEpisode episode) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) {
          void run(VoidCallback action) {
            Navigator.of(dialogContext).pop();
            action();
          }

          return AppDialog(
            title: 'Episodio ${episode.title}',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (titleOf(episode) case final title?)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                    child: Text(
                      title,
                      style: context.texts.bodyMedium!.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                DialogOption(
                  label: 'Guarda',
                  icon: Icons.play_arrow_rounded,
                  autofocus: true,
                  onTap: () => run(() => play(context, episode)),
                ),
                DialogOption(
                  label: 'Apri con ${CustomPlayer.player.label}',
                  icon: Icons.open_in_new_rounded,
                  onTap: () => run(() => playOutside(episode)),
                ),
                DialogOption(
                  label: 'Commenti',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: () => run(() => openComments(context, episode)),
                ),
              ],
            ),
          );
        },
      );

  void chooseServer(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => DropdownAlert(
      label: 'Server',
      options: servers,
      labelOf: (server) => server.name.label,
      selected: {?server},
      singleChoice: true,
      onChanged: (selected) => selectServer(selected.single),
    ),
  );
}
