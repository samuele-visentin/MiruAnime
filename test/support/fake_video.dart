import 'dart:async';

// The player has no public way to replace the native part.
// ignore: implementation_imports
import 'package:better_player_plus/src/video_player/video_player_platform_interface.dart';
import 'package:flutter/widgets.dart';

/// The native part of the player, with a video of a minute that always works.
class FakeVideoPlatform extends VideoPlayerPlatform {
  /// To call only once: the player keeps the first platform that it finds.
  static void install() => VideoPlayerPlatform.instance = FakeVideoPlatform();

  late StreamController<VideoEvent> _events;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create({Object? bufferingConfiguration}) async => 1;

  @override
  Future<void> setDataSource(int? textureId, DataSource dataSource) async {
    _events.add(
      VideoEvent(
        eventType: VideoEventType.initialized,
        key: dataSource.key,
        duration: const Duration(minutes: 1),
        size: const Size(1920, 1080),
      ),
    );
  }

  @override
  Stream<VideoEvent> videoEventsFor(int? textureId) =>
      (_events = StreamController()).stream;

  @override
  Future<Duration> getPosition(int? textureId) async =>
      const Duration(seconds: 1);

  @override
  Future<DateTime?> getAbsolutePosition(int? textureId) async => null;

  @override
  Widget buildView(int? textureId) => const SizedBox.expand();

  @override
  Future<void> setAutomaticPictureInPicture(
    int? textureId, {
    required bool enabled,
  }) async {}

  @override
  Future<void> setTrackParameters(
    int? textureId,
    int? width,
    int? height,
    int? bitrate,
  ) async {}

  @override
  Future<void> dispose(int? textureId) async {}

  @override
  Future<void> setLooping(int? textureId, {required bool looping}) async {}

  @override
  Future<void> play(int? textureId) async {}

  @override
  Future<void> pause(int? textureId) async {}

  @override
  Future<void> setVolume(int? textureId, double volume) async {}

  @override
  Future<void> setSpeed(int? textureId, double speed) async {}

  @override
  Future<void> setAspectRatio(int? textureId, String aspectRatio) async {}

  @override
  Future<void> seekTo(int? textureId, Duration? position) async {}

  @override
  Future<bool?> isPictureInPictureEnabled(int? textureId) async => false;
}
