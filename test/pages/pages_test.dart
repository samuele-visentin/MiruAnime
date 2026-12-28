import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/main.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_http.dart';
import '../support/objectbox.dart';
import '../support/site_pages.dart';

/// Opens the pages of the app as the user does, with a fake site.
void main() {
  if (objectBoxMissing != null) {
    test('pages', () {}, skip: objectBoxMissing);
    return;
  }

  late bool offline;

  setUpAll(() {
    sharedDio.httpClientAdapter = FakeHttp((_) => json('{"tag_name": "v1.0"}'));
  });

  setUp(() {
    offline = false;
    ObjectBox.store = openTestStore();
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = _NoImages();
    AnimeWorldClient.shared = AnimeWorldClient(
      dio: FakeHttp((request) {
        if (offline) throw Exception('offline');
        return page(switch (request.uri.path) {
          '/' => homePage(),
          '/search' => listPage([request.uri.queryParameters['keyword']!]),
          '/news' =>
            '<div class="post-list"><div class="item row">'
                '<div class="title">Notizia</div></div></div>',
          '/upcoming/' =>
            '<div class="horiznav_nav"><ul><li><a href="/upcoming/w">'
                'Inverno 2027</a></li></ul></div>',
          final path when path.startsWith('/play') => animePage(),
          _ => listPage(['Primo', 'Secondo']),
        });
      }).createDio(),
    );
  });

  /// Lets the requests and the isolates finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> openApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppTheme(TypeTheme.purple),
        child: const MiruAnimeApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, String route) async {
    await openApp(tester);
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(route);
    await settle(tester);
  }

  testWidgets('home shows its sections', (tester) async {
    await openApp(tester);

    expect(find.text('Top Anime'), findsOneWidget);
    expect(find.text('Raccomandati'), findsOneWidget);
    expect(find.text('Inverno 2027'), findsOneWidget);
    expect(find.text('Continua a guardare'), findsNothing);
  });

  testWidgets('home explains an error', (tester) async {
    offline = true;
    await openApp(tester);

    expect(find.byType(DefaultErrorPage), findsOneWidget);
  });

  for (final (route, content) in [
    ('/lastepisode', 'Primo'),
    ('/music', 'Secondo'),
    ('/genres', 'Arti Marziali'),
    ('/categories', 'OVA'),
    ('/advanceSearch', 'Sottotitoli'),
    ('/news', 'Notizia'),
    ('/upcoming', 'Inverno 2027'),
    ('/userlist', 'In corso'),
    ('/setting_page', 'Dark Theme'),
  ]) {
    testWidgets('$route opens', (tester) async {
      await open(tester, route);

      expect(find.text(content), findsWidgets);
    });
  }

  testWidgets('search shows the results', (tester) async {
    await open(tester, '/search');
    await tester.enterText(find.byType(TextField), 'Naruto');
    await settle(tester);

    expect(
      find.descendant(of: find.byType(GridView), matching: find.text('Naruto')),
      findsOneWidget,
    );
  });

  testWidgets('an anime added to the list is shown in the home', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('day-1'));
    await settle(tester);
    expect(find.text('Titolo'), findsOneWidget);
    expect(find.text('Episodio: 12'), findsOneWidget);

    final addButton = find.byType(IconButton).first;
    await tester.tap(addButton);
    await settle(tester);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(find.text('Continua a guardare'), findsOneWidget);
  });
}

/// Images can't be downloaded in the tests.
class _NoImages extends Fake implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool? withProgress,
  }) => Stream.error(Exception('No images'));
}
