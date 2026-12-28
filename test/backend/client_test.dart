import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/globals/video_url.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';

import '../support/fake_http.dart';
import '../support/site_pages.dart';

const site = 'https://www.animeworld.ac';

AnimeWorldClient clientFor(FakeHttp http) =>
    AnimeWorldClient(dio: http.createDio());

void main() {
  group('getPage', () {
    test('follows redirects and sends the cookies they set', () async {
      final http = FakeHttp(
        (request) => request.uri.path == '/'
            ? redirect('http://www.animeworld.ac/home', cookie: 'a=1; Path=/')
            : page('ok'),
      );

      final response = await clientFor(http).getPage('$site/');

      expect(response.data, 'ok');
      expect(http.urls, ['$site/', '$site/home']);
      expect(http.requests.last.headers['cookie'], 'a=1');
    });

    test('runs the page that sets a cookie and reloads', () async {
      final http = FakeHttp(
        (request) => request.headers['cookie'] == null
            ? page(
                '<html><script>document.cookie="AWCookie=xyz ; path=/";'
                'location.href="http://www.animeworld.ac/?d=1";</script></html>',
              )
            : page('ok'),
      );
      final client = clientFor(http);

      expect((await client.getPage('$site/')).data, 'ok');
      expect(http.requests.last.headers['cookie'], 'AWCookie=xyz');

      // The cookie is kept for the next pages.
      await client.getPage('$site/other');
      expect(http.requests, hasLength(3));
    });

    test('ignores a cookie that is not valid', () async {
      final http = FakeHttp(
        (request) => request.uri.path == '/'
            ? redirect('/home', cookie: '=;;')
            : page('ok'),
      );

      expect((await clientFor(http).getPage('$site/')).data, 'ok');
    });

    test('gives up on endless redirects', () async {
      final http = FakeHttp((_) => redirect('/'));

      await expectLater(
        clientFor(http).getPage('$site/'),
        throwsA(isA<AnimeWorldException>()),
      );
      expect(http.requests.length, lessThan(10));
    });

    test('opens links saved with an old domain of the site', () async {
      final http = FakeHttp((_) => page('ok'));

      await clientFor(http).getPage('https://www.animeworld.tv/play/x.id');

      expect(http.urls, ['$site/play/x.id']);
    });
  });

  group('the other requests', () {
    // The cookie of the site can expire at any moment, not only on a page.
    FakeHttp withCookie(String answer) => FakeHttp(
      (request) => request.headers['cookie'] == null
          ? page(
              "<script>document.cookie = 'a=1; path=/'; "
              'document.cookie = `b=2`;location.reload()</script>',
            )
          : json(answer),
    );

    test('get the cookies of the site too', () async {
      final http = withCookie('{"ok": 1}');

      expect(await clientFor(http).getJson('$site/api'), {'ok': 1});
      expect(http.urls, ['$site/api', '$site/api']);
      expect(http.requests.last.headers['cookie'], 'a=1; b=2');
    });

    test('are repeated in the same way after getting them', () async {
      final http = withCookie('done');
      final body = await clientFor(http)
          .post('$site/comments', headers: {'csrf-token': 't'});

      expect(body, 'done');
      expect(http.requests.map((request) => request.method), ['POST', 'POST']);
      expect(http.requests.last.headers['csrf-token'], 't');
    });

    test('never send the cookies to another site', () async {
      final http = FakeHttp(
        (request) => request.uri.host == 'www.animeworld.ac'
            ? redirect('https://other.site/x', cookie: 'a=1; Path=/')
            : json('{}'),
      );
      await clientFor(http).getJson('$site/api');

      expect(http.requests.last.uri.host, 'other.site');
      expect(http.requests.last.headers['cookie'], isNull);
    });

    test('explain an answer that is not valid', () async {
      for (final answer in ['<html>Errore</html>', '[]']) {
        await expectLater(
          clientFor(FakeHttp((_) => page(answer))).getJson('$site/api'),
          throwsA(isA<AnimeWorldException>()),
        );
      }
    });
  });

  group('scraper', () {
    AnimeWorldEpisode episode() => AnimeWorldEpisode(
      title: '1',
      commentID: '1',
      dataID: 'abc',
      isFinal: false,
      referer: '$site/play/x',
    );

    test('searches titles with special characters', () async {
      final http = FakeHttp((_) => page(listPage(['Fate/Zero'])));

      final results = await AnimeWorldScraper(client: clientFor(http))
          .getSearchList('A & B #1');

      expect(results.single.title, 'Fate/Zero');
      expect(http.requests.single.uri.queryParameters, {'keyword': 'A & B #1'});
    });

    test('returns the address of a random anime without loading it', () async {
      final http = FakeHttp((_) => redirect('/play/random.id'));

      final url = await AnimeWorldScraper(client: clientFor(http))
          .getRandomAnime();

      expect(url, '$site/play/random.id');
      expect(http.requests, hasLength(1));
    });

    test('extracts the video', () async {
      final http = FakeHttp(
        (_) => json('{"grabber": "https://s.it/?link=https://v.it/1.mp4"}'),
      );
      final scraper = AnimeWorldScraper(client: clientFor(http));

      final own = await scraper.getUrlVideo(episode(), ServerName.animeworld);
      final second = await scraper.getUrlVideo(episode(), ServerName.server2);

      expect(own.urlVideo, 'https://s.it/?link=https://v.it/1.mp4');
      expect(second.urlVideo, 'https://v.it/1.mp4');
      expect(http.requests.first.headers['Referer'], '$site/play/x');
    });

    test('explains when the site does not give the video', () {
      final http = FakeHttp((_) => json('{"error": true}'));

      expect(
        AnimeWorldScraper(client: clientFor(http))
            .getUrlVideo(episode(), ServerName.animeworld),
        throwsA(isA<VideoUrlException>()),
      );
    });
  });
}
