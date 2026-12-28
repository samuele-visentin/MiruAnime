import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/sites/animeworld/parser.dart';
import 'package:miru_anime/objectbox.g.dart';

import '../support/objectbox.dart';
import '../support/site_pages.dart';

void main() {
  const url = 'https://www.animeworld.ac/play/titolo.AbC12';
  final anime = parseAnimePage(animePage(), Uri.parse(url));
  final episodes = anime.servers.first.listEpisode;

  late Store store;
  late AnimeLibrary library;

  setUp(() {
    store = openTestStore();
    library = AnimeLibrary(store: store);
  });
  tearDown(() => store.close());

  group('AnimeLibrary', () {
    test('adds an anime only once', () async {
      library.add(anime, url: url);
      library.add(anime, url: url);

      final saved = (await library.watchAll().first).single;
      expect(saved.animeID, 'AbC12');
      expect(saved.currentEpisode, '-');
      expect(saved.userFinishedToWatch, isFalse);
    });

    test('remembers the last episode', () async {
      library.add(anime, url: url);
      library.markWatched(anime, episodes.first, url: url);

      final saved = (await library.watchOngoing().first).single;
      expect(saved.currentEpisode, '1');
    });

    test('an anime is finished after its last episode', () async {
      library.add(anime, url: url);
      library.markWatched(anime, episodes.last, url: url);

      expect(await library.watchOngoing().first, isEmpty);
      expect(
        (await library.watchAll().first).single.userFinishedToWatch,
        isTrue,
      );
    });

    test('does not add an anime just because it was watched', () async {
      library.markWatched(anime, episodes.first, url: url);

      expect(await library.watchAll().first, isEmpty);
    });

    test('watch follows the changes', () async {
      final isSaved = library.watch(anime.animeID).map((e) => e != null);
      final expectation = expectLater(
        isSaved,
        emitsInOrder([false, true, false]),
      );
      await pumpEventQueue();
      library.add(anime, url: url);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      library.remove(anime.animeID);

      await expectation;
    });
  }, skip: objectBoxMissing);
}
