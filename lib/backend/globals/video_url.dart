class DirectUrlVideo {
  final String urlVideo;
  final Map<String, String> headers;

  const DirectUrlVideo(this.urlVideo, this.headers);
}

/// Thrown when the address of a video can't be obtained from a server.
class VideoUrlException implements Exception {
  final String message;

  const VideoUrlException(this.message);

  @override
  String toString() => message;
}

/// Returns the first match of [regex] in [text], or throws a
/// [VideoUrlException] that says which [server] has changed.
RegExpMatch matchOrThrow(RegExp regex, String? text, String server) {
  final match = regex.firstMatch(text ?? '');
  if (match == null) {
    throw VideoUrlException('$server: indirizzo del video non trovato');
  }
  return match;
}
