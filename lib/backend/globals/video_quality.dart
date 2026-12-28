import 'dart:math';

import 'package:dio/dio.dart';
import 'package:miru_anime/backend/globals/http_client.dart';
import 'package:miru_anime/backend/globals/video_url.dart';

/// One of the versions of a video.
class VideoQuality {
  final String label;
  final String url;

  const VideoQuality(this.label, this.url);
}

/// The usual name of a quality, such as 1080p. The shortest side is used, so that
/// wide films and vertical videos have the name that everyone expects.
String qualityLabel(int width, int height) {
  // A film can be 1920x800, and it is still 1080p.
  final lines = width > height ? max(height, (width * 9 / 16).round()) : width;
  return '${lines}p';
}

/// The qualities of [video] if it is an HLS master playlist, from the highest.
/// It is empty for the other videos, or if the playlist can't be read: in that
/// case the player opens the original address.
Future<List<VideoQuality>> loadHlsQualities(
  DirectUrlVideo video, {
  Dio? dio,
}) async {
  if (!Uri.parse(video.urlVideo).path.endsWith('.m3u8')) return const [];
  try {
    final response = await (dio ?? sharedDio).get<String>(
      video.urlVideo,
      options: Options(
        headers: video.headers,
        responseType: ResponseType.plain,
      ),
    );
    return parseHlsMaster(response.data ?? '', response.realUri);
  } on DioException {
    return const [];
  }
}

final _attribute = RegExp('([A-Z0-9-]+)=("[^"]*"|[^,]*)');

Map<String, String> _attributes(String line) => {
  for (final match in _attribute.allMatches(line.substring(line.indexOf(':'))))
    match[1]!: match[2]!.replaceAll('"', ''),
};

/// Reads the qualities of a master playlist, which was loaded from [url].
///
/// Playing directly the playlist of a quality is the only way to be sure that the
/// player doesn't choose a lower one. It can't be done if the audio is apart: the
/// video would be silent.
List<VideoQuality> parseHlsMaster(String playlist, Uri url) {
  final lines = playlist
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final hasSeparateAudio = lines
      .where((line) => line.startsWith('#EXT-X-MEDIA:'))
      .map(_attributes)
      .any((media) => media['TYPE'] == 'AUDIO' && media['URI'] != null);
  if (hasSeparateAudio) return const [];

  final found = <({int pixels, int bandwidth, String label, String url})>[];
  for (final (index, line) in lines.indexed) {
    if (!line.startsWith('#EXT-X-STREAM-INF:')) continue;
    final address = lines
        .skip(index + 1)
        .where((line) => !line.startsWith('#'))
        .firstOrNull;
    if (address == null) continue;
    final attributes = _attributes(line);
    final bandwidth = int.tryParse(attributes['BANDWIDTH'] ?? '') ?? 0;
    final size = (attributes['RESOLUTION'] ?? '')
        .split('x')
        .map(int.tryParse)
        .nonNulls
        .toList();
    final bitrate = '${(bandwidth / 1e6).toStringAsFixed(1)} Mbit/s';
    found.add((
      pixels: size.length == 2 ? size[0] * size[1] : 0,
      bandwidth: bandwidth,
      label: size.length == 2 ? qualityLabel(size[0], size[1]) : bitrate,
      url: url.resolve(address).toString(),
    ));
  }
  found.sort(
    (a, b) => a.pixels != b.pixels
        ? b.pixels.compareTo(a.pixels)
        : b.bandwidth.compareTo(a.bandwidth),
  );
  // Of the same quality, the one with the highest bitrate is enough.
  final labels = <String>{};
  return [
    for (final quality in found)
      if (labels.add(quality.label)) VideoQuality(quality.label, quality.url),
  ];
}
