import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/fake_http.dart';
import '../support/fake_video.dart';
import '../support/site_pages.dart';

class _FakeLauncher extends UrlLauncherPlatform {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

void main() {
  late _FakeLauncher launcher;

  setUpAll(FakeVideoPlatform.install);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    UrlLauncherPlatform.instance = launcher = _FakeLauncher();
  });
  tearDown(() => CustomPlayer.player = Player.browser);

  Future<void> show(WidgetTester tester, Player player, Size size) async {
    CustomPlayer.player = player;
    tester.useScreen(size);
    final details = (await tester.runAsync(
      () => openDetails(
        body: animePage(otherServer: false, episodes: ['1', '2']),
      ),
    ))!;
    AnimeWorldClient.shared = AnimeWorldClient(
      dio: FakeHttp((_) => json('{"grabber": "https://video/1.mp4"}'))
          .createDio(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(
          body: AnimeContent(details: details, anime: details.anime!),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Whether the episode was opened in the app. Closes the player.
  Future<bool> isPlayedInside(WidgetTester tester) async {
    await tester.settle();
    final isInside = find.byType(AppVideoPlayer).evaluate().isNotEmpty;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    return isInside;
  }

  final episode = find.textContaining('Episodio 2');
  final outsideButton = find.byIcon(Icons.open_in_new_rounded);
  final insideButton = find.byIcon(Icons.smart_display_outlined);

  testWidgets('with the browser an episode opens in the app', (tester) async {
    await show(tester, Player.browser, phone);
    expect(insideButton, findsNothing);
    await tester.tap(episode);

    expect(await isPlayedInside(tester), isTrue);
    expect(launcher.opened, isEmpty);
  });

  testWidgets('and its button opens the browser', (tester) async {
    await show(tester, Player.browser, phone);
    await tester.tap(outsideButton.last);

    expect(await isPlayedInside(tester), isFalse);
    expect(launcher.opened, ['https://video/1.mp4']);
  });

  testWidgets('with another app an episode opens there', (tester) async {
    await show(tester, Player.vlc, phone);
    expect(outsideButton, findsNothing);
    await tester.tap(episode);

    expect(await isPlayedInside(tester), isFalse);
    expect(launcher.opened, ['vlc://https://video/1.mp4']);
  });

  testWidgets('and so does the main button', (tester) async {
    await show(tester, Player.vlc, phone);
    await tester.tap(find.text('Guarda episodio 1'));

    expect(await isPlayedInside(tester), isFalse);
    expect(launcher.opened, ['vlc://https://video/1.mp4']);
  });

  testWidgets('while the button of the episode opens it in the app', (
    tester,
  ) async {
    await show(tester, Player.vlc, phone);
    await tester.tap(insideButton.last);

    expect(await isPlayedInside(tester), isTrue);
    expect(launcher.opened, isEmpty);
  });

  testWidgets('on television the other choice is in the menu', (tester) async {
    await show(tester, Player.vlc, television);
    // Holding the confirmation key is the same.
    await tester.longPress(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.text('Guarda con VLC'), findsOneWidget);
    await tester.tap(find.text('Guarda in questa app'));

    expect(await isPlayedInside(tester), isTrue);
    expect(launcher.opened, isEmpty);
  });

  testWidgets('on television the remote control opens the other app', (
    tester,
  ) async {
    await show(tester, Player.vlc, television);
    // The main button has the focus.
    await tester.sendKeyEvent(LogicalKeyboardKey.select);

    expect(await isPlayedInside(tester), isFalse);
    expect(launcher.opened, ['vlc://https://video/1.mp4']);
  });
}
