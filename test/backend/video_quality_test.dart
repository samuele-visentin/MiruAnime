import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/backend/globals/video_quality.dart';
import 'package:miru_anime/backend/globals/video_url.dart';

import '../support/fake_http.dart';

const _master = '''
#EXTM3U
#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360,CODECS="avc1.4d401e,mp4a.40.2"
360/index.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=2000000,RESOLUTION=1920x1080
low/index.m3u8
#EXT-X-STREAM-INF:RESOLUTION=1920x1080,BANDWIDTH=5000000
https://other.site/1080.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=1500000,RESOLUTION=1280x720
/720.m3u8
''';

void main() {
  final url = Uri.parse('https://video.site/a/master.m3u8?token=1');

  test('the qualities are named as everyone expects', () {
    expect(qualityLabel(1920, 1080), '1080p');
    expect(qualityLabel(1920, 800), '1080p');
    expect(qualityLabel(1440, 1080), '1080p');
    expect(qualityLabel(720, 1280), '720p');
  });

  test('the highest is the first, each one only once', () {
    final qualities = parseHlsMaster(_master, url);

    expect(qualities.map((quality) => (quality.label, quality.url)), [
      ('1080p', 'https://other.site/1080.m3u8'),
      ('720p', 'https://video.site/720.m3u8'),
      ('360p', 'https://video.site/a/360/index.m3u8'),
    ]);
  });

  test('without a resolution there is the bitrate', () {
    final qualities = parseHlsMaster(
      '#EXT-X-STREAM-INF:BANDWIDTH=1000000\na\n'
      '#EXT-X-STREAM-INF:BANDWIDTH=2500000\nb',
      url,
    );

    expect(qualities.map((quality) => quality.label), [
      '2.5 Mbit/s',
      '1.0 Mbit/s',
    ]);
  });

  test('a playlist with the audio apart is left to the player', () {
    const audio = '#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",URI="audio.m3u8"\n';
    expect(parseHlsMaster('$audio$_master', url), isEmpty);
  });

  test('a playlist with only one quality has no list', () {
    expect(parseHlsMaster('#EXTM3U\n#EXTINF:9,\n1.ts', url), isEmpty);
  });

  group('loading', () {
    test('sends the headers of the video', () async {
      final http = FakeHttp((_) => page(_master));
      final qualities = await loadHlsQualities(
        DirectUrlVideo('$url', {'Referer': 'https://site'}),
        dio: http.createDio(),
      );

      expect(qualities, hasLength(3));
      expect(http.requests.single.headers['Referer'], 'https://site');
    });

    test('is not needed for the other videos', () async {
      final http = FakeHttp((_) => page(''));
      final qualities = await loadHlsQualities(
        const DirectUrlVideo('https://video.site/a.mp4', {}),
        dio: http.createDio(),
      );

      expect(qualities, isEmpty);
      expect(http.requests, isEmpty);
    });

    test('leaves the video to the player if it fails', () async {
      final http = FakeHttp(
        (request) => throw DioException(requestOptions: request),
      );
      expect(
        await loadHlsQualities(
          DirectUrlVideo('$url', const {}),
          dio: http.createDio(),
        ),
        isEmpty,
      );
    });
  });
}
