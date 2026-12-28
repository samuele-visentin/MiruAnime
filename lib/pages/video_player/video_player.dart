import 'package:better_player_plus/better_player_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/globals/video_quality.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/video_player/full_screen_rotation.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';

class AppVideoPlayer extends StatefulWidget {
  final AnimeWorldEpisode episode;
  final ServerName nameServer;
  final String animeName;

  /// Where the video starts.
  final Duration startAt;

  /// Called every few seconds while the video plays.
  final void Function(Duration position, Duration duration)? onProgress;
  const AppVideoPlayer({
    super.key,
    required this.episode,
    required this.nameServer,
    required this.animeName,
    this.startAt = Duration.zero,
    this.onProgress,
  });

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  AnimeWorldEpisode get _episode => widget.episode;
  ServerName get _name => widget.nameServer;
  static const _seekStep = Duration(seconds: 10);
  static const _progressStep = Duration(seconds: 5);

  late final Future<void> _url;
  late final BetterPlayerController _controller;

  /// Null where turning the device doesn't open the full screen.
  FullScreenRotation? _rotation;
  final GlobalKey _key = GlobalKey();

  /// The last position given to [AppVideoPlayer.onProgress].
  late Duration _reported = widget.startAt;

  /// From the highest, empty if the video has only one.
  List<VideoQuality> _qualities = const [];

  /// What the menu of the player shows, with the current one selected.
  final _resolutions = <String, String>{};

  @override
  void initState() {
    super.initState();
    _controller = BetterPlayerController(
      BetterPlayerConfiguration(
        fit: BoxFit.contain,
        autoPlay: true,
        startAt: widget.startAt,
        allowedScreenSleep: false,
        // Not fullScreenByDefault: it is applied before the player is on the
        // screen, so the player only believes to be in full screen, and the
        // first press of the button does nothing.
        routePageBuilder: (_, _, _, player) =>
            _FullScreenVideo(onShown: _rotation?.onShown, child: player),
        showPlaceholderUntilPlay: true,
        //placeholderOnTop: true,
        deviceOrientationsAfterFullScreen: Device.orientations,
        aspectRatio: 16 / 9,
        autoDispose: true,
        // The texts are in Italian like the rest of the app, whatever language
        // the player looks for.
        translations: [
          for (final language in const ['it', 'en'])
            BetterPlayerTranslations(
              languageCode: language,
              generalDefaultError: 'Il video non si apre',
              generalNone: 'Nessuno',
              generalDefault: 'Predefinito',
              generalRetry: 'Riprova',
              overflowMenuPlaybackSpeed: 'Velocità',
              overflowMenuQuality: 'Qualità',
            ),
        ],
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
    if (Device.formFactor?.isPhone ?? false) {
      _rotation = FullScreenRotation(_controller)..start();
    }
    _url = _loadVideo();
  }

  Future<void> _loadVideo() async {
    final video = await AnimeWorldScraper().getUrlVideo(_episode, _name);
    _qualities = await loadHlsQualities(video);
    for (final quality in _qualities) {
      _resolutions[quality.label] = quality.url;
    }
    // The user may have closed the page, and with it the controller.
    if (!mounted) return;
    _controller.addEventsListener(changeAspectRatio);
    _controller.addEventsListener(_reportProgress);
    final best = _qualities.firstOrNull;
    await _controller.setupDataSource(
      BetterPlayerDataSource.network(
        best?.url ?? video.urlVideo,
        headers: video.headers,
        qualities: _resolutions,
        videoFormat: best == null ? null : BetterPlayerVideoFormat.hls,
      ),
    );
    // The player is built in the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _rotation?.onPlayerReady();
    });
  }

  void changeAspectRatio(BetterPlayerEvent event) {
    if (event.betterPlayerEventType == BetterPlayerEventType.initialized) {
      final video = _controller.videoPlayerController?.value;
      if (video != null) {
        _controller.setOverriddenAspectRatio(video.aspectRatio);
        _showOnlyQuality(video.size);
      }
    }
  }

  void _reportProgress(BetterPlayerEvent event) {
    final video = _controller.videoPlayerController?.value;
    final duration = video?.duration;
    // At the start, and while the quality changes, the position is zero.
    if (video == null || duration == null || video.position == Duration.zero) {
      return;
    }
    final isFinished =
        event.betterPlayerEventType == BetterPlayerEventType.finished;
    if (!isFinished && (video.position - _reported).abs() < _progressStep) {
      return;
    }
    _reported = isFinished ? duration : video.position;
    widget.onProgress?.call(_reported, duration);
  }

  /// Without a list of qualities, the menu shows the one of the video.
  void _showOnlyQuality(Size? size) {
    final url = _controller.betterPlayerDataSource?.url;
    if (_resolutions.isNotEmpty || url == null) return;
    if (size == null || size.isEmpty) return;
    _resolutions[qualityLabel(size.width.round(), size.height.round())] = url;
  }

  @override
  void dispose() {
    _rotation?.dispose();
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

/// The page that the player opens in full screen.
class _FullScreenVideo extends StatefulWidget {
  final VoidCallback? onShown;
  final Widget child;
  const _FullScreenVideo({required this.onShown, required this.child});

  @override
  State<_FullScreenVideo> createState() => _FullScreenVideoState();
}

class _FullScreenVideoState extends State<_FullScreenVideo> {
  @override
  void initState() {
    super.initState();
    widget.onShown?.call();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    resizeToAvoidBottomInset: false,
    body: Center(child: widget.child),
  );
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
