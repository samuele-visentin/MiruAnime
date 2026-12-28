import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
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
  /// Whether the user has chosen an app to watch all the episodes. The browser
  /// is only a way out, when the player of this app isn't enough.
  static bool get prefersOutside => CustomPlayer.player != Player.browser;

  /// The one of the button for [openElsewhere].
  static IconData get elsewhereIcon =>
      prefersOutside ? Icons.smart_display_outlined : Icons.open_in_new_rounded;

  /// Plays [episode] where the user prefers.
  void open(BuildContext context, AnimeWorldEpisode episode) =>
      prefersOutside ? playOutside(episode) : play(context, episode);

  /// Plays [episode] where [open] doesn't.
  void openElsewhere(BuildContext context, AnimeWorldEpisode episode) =>
      prefersOutside ? play(context, episode) : playOutside(episode);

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
      fullscreen: true,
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
      showAppDialog<void>(
        context: context,
        isSheet: true,
        builder: (dialogContext) {
          void run(VoidCallback action) {
            Navigator.of(dialogContext).pop();
            action();
          }

          return AppDialog(
            title: 'Episodio ${episode.title}',
            message: titleOf(episode),
            options: [
              DialogOption(
                label: prefersOutside
                    ? 'Guarda con ${CustomPlayer.player.label}'
                    : 'Guarda',
                icon: Icons.play_arrow_rounded,
                autofocus: true,
                onTap: () => run(() => open(context, episode)),
              ),
              DialogOption(
                label: prefersOutside
                    ? 'Guarda in questa app'
                    : 'Apri con ${CustomPlayer.player.label}',
                icon: elsewhereIcon,
                onTap: () => run(() => openElsewhere(context, episode)),
              ),
              DialogOption(
                label: 'Commenti',
                icon: Icons.chat_bubble_outline_rounded,
                onTap: () => run(() => openComments(context, episode)),
              ),
            ],
          );
        },
      );

  void chooseServer(BuildContext context) => showAppDialog<void>(
    context: context,
    isSheet: true,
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
