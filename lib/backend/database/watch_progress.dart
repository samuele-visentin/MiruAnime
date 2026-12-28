import 'package:miru_anime/backend/models/server.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How far the user got with an anime, also if it isn't in the library.
class WatchProgress {
  /// The title of the last episode opened.
  final String episode;
  final Duration position;

  /// Whether the user got to the end of [episode].
  final bool isFinished;

  const WatchProgress(
    this.episode, {
    this.position = Duration.zero,
    this.isFinished = false,
  });

  /// The last part of an episode is the ending theme, that many skip.
  static const _finishedFrom = 0.9;

  WatchProgress.at(AnimeWorldEpisode episode, this.position, Duration duration)
    : episode = episode.title,
      isFinished =
          duration > Duration.zero && position >= duration * _finishedFrom;

  static const _prefix = 'progress/';
  static String _key(String animeID) => '$_prefix$animeID';

  /// Null if no episode of the anime was ever opened.
  static Future<WatchProgress?> load(String animeID) async {
    final prefs = await SharedPreferences.getInstance();
    return switch (prefs.getStringList(_key(animeID))) {
      [final episode, final seconds, final isFinished] => WatchProgress(
        episode,
        position: Duration(seconds: int.tryParse(seconds) ?? 0),
        isFinished: isFinished == 'true',
      ),
      _ => null,
    };
  }

  Future<void> save(String animeID) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key(animeID), [
      episode,
      '${position.inSeconds}',
      '$isFinished',
    ]);
  }

  /// Forgets all the anime, apart from [animeIDs].
  static Future<void> forgetExcept(Set<String> animeIDs) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = animeIDs.map(_key).toSet();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix) && !kept.contains(key)) {
        await prefs.remove(key);
      }
    }
  }

  static Future<void> forget(String animeID) async =>
      (await SharedPreferences.getInstance()).remove(_key(animeID));
}
