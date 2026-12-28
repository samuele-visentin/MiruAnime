import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/models/episode_info.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/episode_catalogue.dart';
import 'package:miru_anime/main.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/sliding_tabs.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_http.dart';
import 'objectbox.dart';
import 'site_pages.dart';

/// The size of the screens to try, in logical pixels.
const phone = Size(390, 844);
const tablet = Size(1180, 820);
const television = Size(960, 540);

/// One of the tabs that can be slid. Its text is drawn twice, so it can't be
/// found by that.
Finder slidingTab(String label) => find.descendant(
  of: find.byType(SlidingTabs),
  matching: find.byWidgetPredicate(
    (widget) => widget is Pressable && widget.semanticLabel == label,
  ),
);

/// The content of a page of the fake site, by address.
String defaultSite(Uri uri) => switch (uri.path) {
  '/' => homePage(),
  '/search' => listPage([uri.queryParameters['keyword']!]),
  '/news' =>
    '<div class="post-list"><div class="item row">'
        '<div class="title">Notizia</div></div></div>',
  '/upcoming/' =>
    '<div class="horiznav_nav"><ul><li><a href="/upcoming/w">'
        'Inverno 2027</a></li></ul></div>',
  final path when path.startsWith('/play') => animePage(),
  _ => listPage(['Primo', 'Secondo']),
};

/// Prepares an empty database and a fake site for the next test. ani.zip has the
/// given [episodes].
void setUpApp([
  String Function(Uri uri) site = defaultSite,
  Map<int, EpisodeInfo> episodes = const {},
]) {
  EpisodeCatalogue.shared = EpisodeCatalogue();
  ObjectBox.store = openTestStore();
  SharedPreferences.setMockInitialValues({});
  CachedNetworkImageProvider.defaultCacheManager = FakeImages();
  sharedDio.httpClientAdapter = FakeHttp(
    (request) => json(
      request.uri.host == 'api.ani.zip'
          ? aniZipEpisodes(episodes)
          : '{"tag_name": "v1.0"}',
    ),
  );
  AnimeWorldClient.shared = AnimeWorldClient(
    dio: FakeHttp(
      (request) => request.uri.path == '/random'
          ? redirect('/play/titolo.id')
          : page(site(request.uri)),
    ).createDio(),
  );
}

/// The answer of ani.zip with the given episodes.
String aniZipEpisodes(Map<int, EpisodeInfo> episodes) => jsonEncode({
  'episodes': {
    for (final MapEntry(key: number, value: episode) in episodes.entries)
      '$number': {
        'title': {'en': episode.title},
        'image': episode.image,
      },
  },
});

extension AppTester on WidgetTester {
  /// Lets the requests and the isolates finish.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await pump(const Duration(milliseconds: 500));
    }
  }

  void useScreen(Size size) {
    view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(view.reset);
    Device.isTv = size == television;
    addTearDown(() => Device.isTv = false);
  }

  Future<void> openApp([
    Size size = phone,
    TypeTheme theme = TypeTheme.purple,
  ]) async {
    useScreen(size);
    await pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppTheme(theme),
        child: const MiruAnimeApp(),
      ),
    );
    await settle();
  }

  /// Presses a key of the remote control.
  Future<void> pressKey(LogicalKeyboardKey key) async {
    await sendKeyEvent(key);
    await settle();
  }

  Future<void> tapAndSettle(Finder finder) async {
    if (finder.hitTestable().evaluate().isEmpty) {
      await ensureVisible(finder);
      await pump();
    }
    await tap(finder);
    await settle();
  }
}

/// Images can't be downloaded in the tests.
/// Images that can't be loaded or, with [loading], that never finish to.
class FakeImages extends Fake implements BaseCacheManager {
  final bool loading;
  FakeImages({this.loading = false});

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool? withProgress,
  }) => loading
      ? StreamController<FileResponse>().stream
      : Stream.error(Exception('No images'));
}
