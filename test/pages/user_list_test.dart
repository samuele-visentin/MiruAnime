import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/saved_media_ids.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/anime_page/versions_view.dart';
import 'package:miru_anime/pages/user_list_page/user_list_page.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_http.dart';
import '../support/fake_lists.dart';
import '../support/objectbox.dart';

class _Library extends Fake implements AnimeLibrary {
  final List<AnimeDatabase> saved;
  _Library(this.saved);

  @override
  Stream<List<AnimeDatabase>> watchAll() => Stream.value(saved);
}

void main() {
  late FakeSite anilist, mal;
  late String searchAnswer;

  Future<void> show(WidgetTester tester, [Size size = phone]) async {
    tester.useScreen(size);
    OnlineLists.shared = OnlineLists(sites: [anilist.site, mal.site]);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CurrentTab()..value = AppTab.list,
        child: MaterialApp(
          theme: themeAppPurple,
          home: Scaffold(
            body: UserListPage(
              library: _Library([
                AnimeDatabase(
                  animeID: 'a',
                  title: 'Salvato',
                  imgUrl: '',
                  animeUrl: '/play/a',
                  currentEpisode: '2',
                  time: '2026-01-02',
                  animeIsFinished: false,
                  userFinishedToWatch: false,
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    await tester.settle();
  }

  setUp(() async {
    // The page of an anime uses the real library.
    ObjectBox.store = openTestStore();
    SharedPreferences.setMockInitialValues({});
    await SavedMediaIds.save('a', const MediaIds(myAnimeList: 10));
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
    searchAnswer = '{"animes": []}';
    AnimeWorldClient.shared = AnimeWorldClient(
      dio: FakeHttp(
        (request) => request.uri.path == '/'
            ? page('<meta name="csrf-token" content="t">')
            : json(searchAnswer),
      ).createDio(),
    );
    anilist = FakeSite(AnimeSource.anilist, [
      tracked('Solo AniList', anilist: 1),
    ]);
    mal = FakeSite(AnimeSource.myAnimeList, [
      tracked('Salvato', mal: 10, watched: 4),
      tracked('Visto', mal: 20, status: TrackingStatus.completed),
    ]);
  });
  tearDown(() => OnlineLists.shared = OnlineLists());

  for (final size in [phone, tablet, television]) {
    testWidgets('shows every list, or one at a time, on $size', (tester) async {
      await show(tester, size);
      expect(find.text('Salvato'), findsOneWidget);
      expect(find.text('Episodio 4'), findsOneWidget);
      expect(find.text('Solo AniList'), findsOneWidget);
      expect(find.text('Visto'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('In: Locale, MyAnimeList')),
        findsOne,
      );

      await tester.tapAndSettle(slidingTab('Locale'));
      expect(find.text('Salvato'), findsOneWidget);
      expect(find.text('Solo AniList'), findsNothing);

      await tester.tapAndSettle(slidingTab('AniList'));
      expect(find.text('Salvato'), findsNothing);
      expect(find.text('Solo AniList'), findsOneWidget);

      await tester.tapAndSettle(slidingTab('Tutti'));
      await tester.tapAndSettle(slidingTab('Finiti'));
      expect(find.text('Visto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without accounts there is only the one here', (tester) async {
    anilist.isLogged = mal.isLogged = false;
    await show(tester);

    expect(find.text('Salvato'), findsOneWidget);
    expect(find.text('Episodio 2'), findsOneWidget);
    expect(slidingTab('Tutti'), findsNothing);
    expect(find.text('Solo AniList'), findsNothing);
  });

  testWidgets('says why a list is not up to date', (tester) async {
    mal.error = Exception();
    await show(tester);

    expect(find.textContaining('MyAnimeList non si è aggiornata'), findsOne);
    expect(find.text('Solo AniList'), findsOneWidget);
  });

  testWidgets('says when an anime is not on AnimeWorld', (tester) async {
    await show(tester);
    await tester.tapAndSettle(find.text('Solo AniList'));

    expect(
      find.textContaining('Non l\'ho trovato su AnimeWorld'),
      findsOneWidget,
    );
    expect(find.text('Solo AniList'), findsOneWidget);
  });

  testWidgets('lets the user choose the version', (tester) async {
    String version(String name) =>
        '{"name": "$name", "link": "x", "identifier": "$name", "anilistId": 1}';
    searchAnswer = '{"animes": [${version('Sub')}, ${version('Dub (ITA)')}]}';
    await show(tester);
    await tester.tapAndSettle(find.text('Solo AniList'));

    expect(find.text('Sub'), findsOneWidget);
    expect(find.text('Dub (ITA)'), findsOneWidget);
    expect(find.byType(VersionsView), findsOneWidget);

    // Without a version there is nothing to show.
    await tester.tapAndSettle(find.byType(PageBackButton));
    expect(find.byType(AnimePage), findsNothing);
    expect(find.text('Solo AniList'), findsOneWidget);
  });
}
