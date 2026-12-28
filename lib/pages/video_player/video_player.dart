import 'package:better_player_plus/better_player_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';

class AppVideoPlayer extends StatefulWidget {
  final AnimeWorldEpisode episode;
  final ServerName nameServer;
  final String animeName;
  const AppVideoPlayer({
    super.key,
    required this.episode,
    required this.nameServer,
    required this.animeName,
  });

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  AnimeWorldEpisode get _episode => widget.episode;
  ServerName get _name => widget.nameServer;
  static const _seekStep = Duration(seconds: 10);

  late final Future<void> _url;
  late final BetterPlayerController _controller;
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = BetterPlayerController(
      BetterPlayerConfiguration(
        fit: BoxFit.contain,
        autoPlay: true,
        allowedScreenSleep: false,
        fullScreenByDefault: !Device.isTv,
        showPlaceholderUntilPlay: true,
        //placeholderOnTop: true,
        deviceOrientationsAfterFullScreen: Device.orientations,
        aspectRatio: 16 / 9,
        autoDispose: true,
        errorBuilder: (_, errorMessage) => _VideoError(
          [
            errorMessage,
            _controller.betterPlayerDataSource?.url,
          ].nonNulls.join('\n\n'),
        ),
        controlsConfiguration: BetterPlayerControlsConfiguration(
          enableAudioTracks: false,
          enablePip: false,
          enableSubtitles: false,
          controlBarColor: Colors.black.withValues(alpha: 0.55),
          progressBarBufferedColor: PurpleColors.border,
          controlsHideTime: const Duration(milliseconds: 10),
          enableQualities: true,
          loadingColor: PurpleColors.accent,
          progressBarPlayedColor: PurpleColors.accent,
          progressBarHandleColor: PurpleColors.accent,
          overflowMenuIconsColor: PurpleColors.accent,
          overflowModalColor: Colors.white,
          overflowModalTextColor: Colors.black,
          iconsColor: Colors.white,
        ),
      ),
    );
    _url = _loadVideo();
  }

  Future<void> _loadVideo() async {
    final video = await AnimeWorldScraper().getUrlVideo(_episode, _name);
    // The user may have closed the page, and with it the controller.
    if (!mounted) return;
    _controller.addEventsListener(changeAspectRatio);
    await _controller.setupDataSource(
      BetterPlayerDataSource.network(video.urlVideo, headers: video.headers),
    );
  }

  void changeAspectRatio(BetterPlayerEvent event) {
    if (event.betterPlayerEventType == BetterPlayerEventType.initialized) {
      final video = _controller.videoPlayerController?.value;
      if (video != null) {
        _controller.setOverriddenAspectRatio(video.aspectRatio);
      }
    }
  }

  @override
  void dispose() {
    //_controller.removeEventsListener(changeAspectRatio); We disposing the controller the next line so the listener should be removed with that function
    _controller.dispose();
    super.dispose();
  }

  /// The remote control has no pointer to press the controls on the screen.
  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    if (!Device.isTv || event is KeyUpEvent) return KeyEventResult.ignored;
    final position = _controller.videoPlayerController?.value.position;
    if (position == null) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.select ||
          LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.mediaPlayPause:
        if (event is KeyRepeatEvent) return KeyEventResult.handled;
        (_controller.isPlaying() ?? false)
            ? _controller.pause()
            : _controller.play();
      case LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.mediaRewind:
        _controller.seekTo(
          position > _seekStep ? position - _seekStep : Duration.zero,
        );
      case LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.mediaFastForward:
        _controller.seekTo(position + _seekStep);
      default:
        return KeyEventResult.ignored;
    }
    _controller.setControlsVisibility(isVisible: true);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<void>(
      future: _url,
      builder: (_, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return snapshot.hasError
            ? _VideoError('${snapshot.error}')
            : Align(
                alignment: Device.isTv ? Alignment.center : Alignment.topCenter,
                child: BetterPlayer(controller: _controller, key: _key),
              );
      },
    );
    return Scaffold(
      body: Focus(
        autofocus: Device.isTv,
        onKeyEvent: _onKeyEvent,
        // On television the video fills the screen without opening another page.
        child: Device.isTv
            ? content
            : PageLayout(
                title: widget.animeName,
                subtitle: 'Episodio ${_episode.title}',
                showsBack: true,
                builder: (context) => content,
              ),
      ),
    );
  }
}

class _VideoError extends StatelessWidget {
  final String error;
  const _VideoError(this.error);

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return ListView(
      padding: context.pagePadding,
      children: [
        Text('Il video non si apre', style: texts.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Prova con un altro server. Se il problema continua, apri una issue '
          'su GitHub con questo messaggio:',
          style: texts.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(
          error,
          style: texts.bodySmall!.copyWith(color: context.colors.error),
        ),
      ],
    );
  }
}
