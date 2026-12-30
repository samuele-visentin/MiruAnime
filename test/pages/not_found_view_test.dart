import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/pages/anime_page/not_found_view.dart';
import 'package:miru_anime/pages/search_page/search_page.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_details.dart';
import '../support/fake_http.dart';
import '../support/fake_lists.dart';
import '../support/site_pages.dart';

void main() {
  const title = 'Un titolo molto lungo 2nd Season';
  final listed = mergeLists(const [], {
    AnimeSource.anilist: [tracked(title, anilist: 5)],
  }, const {}).single;
  final similar = [
    for (var i = 1; i <= 8; i++)
      Anime(title: 'Simile $i', link: '/play/$i', thumbnail: ''),
  ];

  /// What was searched in the pages of the site.
  late List<String> searches;
  late Map<String, List<String>> results;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    searches = [];
    results = {};
    AnimeWorldClient.shared = AnimeWorldClient(
      dio: FakeHttp((request) {
        if (request.method == 'POST') return json('{"animes": []}');
        if (request.uri.path == '/search') {
          final text = request.uri.queryParameters['keyword']!;
          searches.add(text);
          return page(listPage(results[text] ?? const []));
        }
        return page('<meta name="csrf-token" content="t">');
      }).createDio(),
    );
  });

  Future<void> show(
    WidgetTester tester,
    Size size,
    List<Anime> similar, {
    VoidCallback? onRetry,
  }) async {
    tester.useScreen(size);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CurrentTab(),
        child: MaterialApp(
          theme: themeAppPurple,
          home: Scaffold(
            body: NotFoundView(
              anime: listed,
              similar: similar,
              onRetry: onRetry ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [phone, tablet, television]) {
    testWidgets('suggests what has a similar name on $size', (tester) async {
      var retries = 0;
      await show(tester, size, similar, onRetry: () => retries++);
      expect(find.text(title), findsOneWidget);
      expect(find.text('Forse cercavi'), findsOneWidget);
      expect(find.widgetWithText(AnimeCard, 'Simile 1'), findsOneWidget);
      // They are seen without scrolling.
      expect(
        tester.getTopLeft(find.byType(AnimeCard).first).dy,
        lessThan(size.height * 0.8),
      );
      await tester.tap(find.text('Riprova'));
      expect(retries, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('without suggestions there is the search on $size', (
      tester,
    ) async {
      await show(tester, size, const []);
      expect(find.text('Forse cercavi'), findsNothing);
      await tester.tap(find.text('Cerca a mano'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<SearchPage>(find.byType(SearchPage)).text,
        'Un titolo molto lungo',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a remote control goes from the suggestions to the buttons', (
    tester,
  ) async {
    await show(tester, television, similar);
    bool hasFocus(Finder finder) => find
        .descendant(
          of: find.byElementPredicate(
            (element) => element == FocusManager.instance.primaryFocus!.context,
          ),
          matching: finder,
        )
        .evaluate()
        .isNotEmpty;
    expect(hasFocus(find.text('Simile 1')), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(
      hasFocus(find.text('Cerca a mano')) || hasFocus(find.text('Riprova')),
      isTrue,
    );
  });

  Future<Object?> open(String title) async {
    final details = AnimeDetails(
      listed: mergeLists(const [], {
        AnimeSource.anilist: [tracked(title, anilist: 5)],
      }, const {}).single,
      library: EmptyLibrary(),
      sync: NoSync(),
      lists: OnlineLists(sites: []),
    );
    addTearDown(details.dispose);
    await details.load();
    return details.error;
  }

  Matcher suggests(List<String> titles) => isA<AnimeNotFoundException>().having(
    (error) => error.similar.map((anime) => anime.title),
    'similar',
    titles,
  );

  test('the similar ones are searched without the season', () async {
    results = {
      'Titolo 2': ['Titolo 2 bis'],
      'Titolo': ['Titolo', 'Titolo 2 bis'],
    };
    expect(
      await open('Titolo 2nd Season'),
      suggests(['Titolo 2 bis', 'Titolo']),
    );
    expect(searches, ['Titolo 2', 'Titolo']);
  });

  test('and with fewer words if there is nothing', () async {
    results = {
      'Uno due': ['Uno due e tre'],
    };
    expect(await open('Uno due tre quattro'), suggests(['Uno due e tre']));
    expect(await open('Niente'), suggests([]));
  });
}
