import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/found_anime.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/parser.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/anime_page/versions_view.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app.dart';
import '../support/fake_http.dart';
import '../support/fake_lists.dart';
import '../support/no_store.dart';

void main() {
  const ids = MediaIds(anilist: 5);
  const title =
      'Un titolo davvero molto lungo che continua ancora: il film della terza '
      'stagione, parte seconda';
  final listed = mergeLists(const [], {
    AnimeSource.anilist: [tracked('Titolo della lista', anilist: 5)],
  }, const {}).single;
  final versions = parseCatalogue({
    'animes': [
      for (final (id, name, dub) in [
        ('a', title, '0'),
        ('b', '$title (ITA)', '1'),
        ('c', '$title (altra)', '0'),
      ])
        {
          'name': name,
          'link': id,
          'identifier': id,
          'anilistId': 5,
          'image': 'https://img/$id.png',
          'dub': dub,
          'year': '1999',
          'episodes': id == 'c' ? '??' : '12',
        },
    ],
  });

  late List<String> chosen;

  setUp(() {
    chosen = [];
    SharedPreferences.setMockInitialValues({});
    CachedNetworkImageProvider.defaultCacheManager = FakeImages();
  });

  Future<void> show(WidgetTester tester, Size size, [double scale = 1]) async {
    tester.useScreen(size);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: themeAppPurple,
        home: Scaffold(
          body: VersionsView(
            anime: listed,
            versions: versions,
            onChosen: (version) => chosen.add(version.animeID),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [const Size(320, 568), phone, tablet, television]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('shows posters and whole titles on $size, text at $scale', (
        tester,
      ) async {
        await show(tester, size, scale);
        expect(find.text('Titolo della lista'), findsOneWidget);
        expect(find.byType(CoverImage), findsNWidgets(3));
        for (final version in versions) {
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(version.title),
              matching: find.byType(RichText),
            ),
          );
          expect(text.maxLines, isNull);
          expect(text.didExceedMaxLines, isFalse);
        }
        expect(find.text('Doppiato in italiano'), findsOneWidget);
        expect(find.text('Sottotitolato'), findsNWidgets(2));
        expect(find.text('1999 · 12 episodi'), findsNWidgets(2));
        expect(find.text('1999'), findsOneWidget);

        for (final version in versions) {
          await tester.ensureVisible(find.text(version.title));
          await tester.pumpAndSettle();
          // With a big text the title can be longer than the screen.
          await tester.tapAt(
            tester.getTopLeft(find.text(version.title)) + const Offset(8, 8),
          );
        }
        expect(chosen, ['a', 'b', 'c']);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a remote control reaches every version', (tester) async {
    await show(tester, television);
    for (final key in [
      LogicalKeyboardKey.select,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.select,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.select,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
    expect(chosen, ['a', 'b', 'c']);
  });

  group('from the list', () {
    late List<String> opened;

    Future<void> open(WidgetTester tester) async {
      opened = [];
      ObjectBox.store = NoStore();
      AnimeWorldClient.shared = AnimeWorldClient(
        dio: FakeHttp((request) {
          opened.add(request.uri.path);
          // A page that loads needs the real database.
          throw Exception('offline');
        }).createDio(),
      );
      await FoundAnime.save(ids, versions);
      tester.useScreen(phone);
      await tester.pumpWidget(
        MaterialApp(theme: themeAppPurple, home: const Text('list')),
      );
      openPage(tester.element(find.text('list')), AnimePage.listed(listed));
      await tester.settle();
      expect(find.byType(VersionsView), findsOneWidget);
    }

    testWidgets('the chosen version is loaded', (tester) async {
      await open(tester);
      await tester.tap(find.text('$title (ITA)'));
      await tester.settle();
      expect(find.byType(VersionsView), findsNothing);
      expect(opened.first, '/play/b.b');
    });

    testWidgets('going back opens nothing', (tester) async {
      await open(tester);
      await tester.tap(find.byType(PageBackButton));
      await tester.settle();
      expect(find.byType(AnimePage), findsNothing);
      expect(find.text('list'), findsOneWidget);
      expect(opened, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  test('what is needed to choose is remembered', () async {
    await FoundAnime.save(ids, versions);
    final found = (await FoundAnime.load(ids))![1];
    expect(found.image, 'https://img/b.png');
    expect(found.isDubbed, isTrue);
    expect(found.year, '1999');
    expect(found.episodes, 12);
  });

  test('versions saved without posters are searched again', () async {
    Map<String, Object> version(String id) => {
      'id': id,
      'title': id,
      'link': id,
    };
    Future<void> save(List<String> ids) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'found/anilist/5',
        jsonEncode({
          'time': DateTime.now().millisecondsSinceEpoch,
          'versions': [for (final id in ids) version(id)],
        }),
      );
    }

    await save(['a', 'b']);
    expect(await FoundAnime.load(ids), isNull);
    // There is nothing to choose.
    await save(['a']);
    expect(await FoundAnime.load(ids), hasLength(1));
  });
}
