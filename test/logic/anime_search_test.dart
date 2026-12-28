import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/logic/anime_search.dart';

List<Anime> found(String title) => [
  Anime(thumbnail: '', title: title, link: ''),
];

void main() {
  const delay = Duration(milliseconds: 450);

  testWidgets('waits for the user to stop typing', (tester) async {
    final searched = <String>[];
    final search = AnimeSearch((title) async {
      searched.add(title);
      return found(title);
    }, delay: delay);

    search.onChanged('one');
    await tester.pump(delay ~/ 2);
    search.onChanged('one  piece ');
    await tester.pump(delay);

    expect(searched, ['one piece']);
    expect(search.results!.single.title, 'one piece');
  });

  testWidgets('does not search after being closed', (tester) async {
    var searches = 0;
    final search = AnimeSearch((title) async {
      searches++;
      return [];
    }, delay: delay);

    search.onChanged('naruto');
    search.dispose();
    await tester.pump(delay);

    expect(searches, 0);
  });

  testWidgets('clearing the text cancels the search', (tester) async {
    var searches = 0;
    final search = AnimeSearch((title) async {
      searches++;
      return [];
    }, delay: delay);

    search.onChanged('naruto');
    search.onChanged('  ');
    await tester.pump(delay);

    expect(searches, 0);
  });

  test('repeats a search only if it failed', () async {
    var searches = 0;
    final search = AnimeSearch((title) async {
      if (++searches == 1) throw Exception('offline');
      return found(title);
    });

    await search.submit('naruto');
    expect(search.error, isNotNull);

    await search.submit('naruto');
    expect(search.error, isNull);

    await search.submit(' naruto ');
    expect(searches, 2);
  });

  test('a slow answer does not replace a more recent one', () async {
    final slow = Completer<List<Anime>>();
    final search = AnimeSearch(
      (title) async => title == 'slow' ? slow.future : found(title),
    );

    final first = search.submit('slow');
    await search.submit('fast');
    slow.complete(found('slow'));
    await first;

    expect(search.results!.single.title, 'fast');
    expect(search.isLoading, isFalse);
  });
}
