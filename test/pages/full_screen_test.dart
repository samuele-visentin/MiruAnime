import 'dart:async';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/pages/video_player/video_player.dart';

import '../support/app.dart';
import '../support/fake_http.dart';
import '../support/fake_video.dart';

/// A phone that turns its screen like the system does: only where the app
/// allows it.
class _Phone {
  final WidgetTester tester;
  bool _isOnItsSide = false;
  List<Object?> _allowed = const ['DeviceOrientation.portraitUp'];

  _Phone(this.tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          _allowed = call.arguments as List<Object?>;
          // The real screen turns a little later.
          Timer.run(_update);
        }
        return null;
      },
    );
    // The player keeps the screen on.
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi'
      '.toggle',
      (_) async => const StandardMessageCodec().encodeMessage([null]),
    );
    _update();
  }

  bool get isScreenOnItsSide =>
      tester.view.physicalSize.width > tester.view.physicalSize.height;

  void _update() {
    bool allows(String orientation) =>
        _allowed.any((allowed) => '$allowed'.contains(orientation));
    final isLandscape =
        allows('landscape') && (_isOnItsSide || !allows('portrait'));
    tester.view.physicalSize = isLandscape ? phone.flipped * 2 : phone * 2;
  }

  Future<void> turn({required bool onItsSide}) async {
    _isOnItsSide = onItsSide;
    _update();
    await settle();
  }

  /// Also the timers of the rotation finish.
  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }
}

void main() {
  setUpAll(FakeVideoPlatform.install);

  final fullScreen = find.byWidgetPredicate(
    (widget) => widget is Scaffold && widget.backgroundColor == Colors.black,
  );
  final enterButton = find.byIcon(Icons.fullscreen_outlined);
  final exitButton = find.byIcon(Icons.fullscreen_exit_outlined);

  Future<_Phone> open(WidgetTester tester, {bool onItsSide = false}) async {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    AnimeWorldClient.shared = AnimeWorldClient(
      dio: FakeHttp((_) => json('{"grabber": "https://video/1.mp4"}'))
          .createDio(),
    );
    tester.useScreen(phone);
    final device = _Phone(tester).._isOnItsSide = onItsSide;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple.copyWith(platform: defaultTargetPlatform),
        home: AppVideoPlayer(
          episode: AnimeWorldEpisode(
            title: '1',
            commentID: 'c',
            dataID: 'd',
            isFinal: false,
            referer: 'https://www.animeworld.ac/play/a',
          ),
          nameServer: ServerName.animeworld,
          animeName: 'Titolo',
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await device.settle();
    return device;
  }

  /// The player can still have some timers.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  /// The controls have to be visible to press a [button].
  Future<void> press(WidgetTester tester, _Phone device, Finder button) async {
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: button, matching: find.byType(AnimatedOpacity)).first,
    );
    if (opacity.opacity == 0) {
      await tester.tapAt(tester.getCenter(find.byType(AspectRatio).last));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.tap(button);
    await device.settle();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    final variant = TargetPlatformVariant.only(platform);

    testWidgets('one press opens the full screen, and one closes it', (
      tester,
    ) async {
      final device = await open(tester);
      expect(fullScreen, findsNothing);

      await press(tester, device, enterButton);
      expect(fullScreen, findsOneWidget);
      expect(device.isScreenOnItsSide, isTrue);

      await press(tester, device, exitButton);
      expect(fullScreen, findsNothing);
      expect(device.isScreenOnItsSide, isFalse);
      await close(tester);
    }, variant: variant);
  }

  testWidgets('turning the phone opens and closes the full screen', (
    tester,
  ) async {
    final device = await open(tester);
    for (var i = 0; i < 2; i++) {
      await device.turn(onItsSide: true);
      expect(fullScreen, findsOneWidget);
      await device.turn(onItsSide: false);
      expect(fullScreen, findsNothing);
    }
    await close(tester);
  });

  testWidgets('a phone already on its side starts in full screen', (
    tester,
  ) async {
    await open(tester, onItsSide: true);
    expect(fullScreen, findsOneWidget);
    await close(tester);
  });

  testWidgets('the button closes it also if the phone is on its side', (
    tester,
  ) async {
    final device = await open(tester);
    await device.turn(onItsSide: true);
    await press(tester, device, exitButton);
    expect(fullScreen, findsNothing);

    // It works again after the phone has been straight.
    await device.turn(onItsSide: false);
    await device.turn(onItsSide: true);
    expect(fullScreen, findsOneWidget);
    await close(tester);
  });

  testWidgets('the full screen of the button stays with a straight phone', (
    tester,
  ) async {
    final device = await open(tester);
    await press(tester, device, enterButton);
    await device.turn(onItsSide: true);
    await device.turn(onItsSide: false);
    expect(fullScreen, findsOneWidget);
    expect(device.isScreenOnItsSide, isTrue);
    await close(tester);
  });

  testWidgets('the other pages stay straight', (tester) async {
    final device = await open(tester);
    await close(tester);
    await device.turn(onItsSide: true);
    expect(device.isScreenOnItsSide, isFalse);
  });
}
