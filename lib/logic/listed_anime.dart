import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';

/// An anime of the user, that can be in more lists.
class ListedAnime extends Anime {
  final Set<AnimeSource> sources;
  final MediaIds ids;
  final List<String> titles;
  final bool isFinished;
  final DateTime updated;

  /// What the user did with the anime, such as "Episodio 3".
  final String label;

  /// The poster of the online list, or null if the anime is only on the device.
  final String? cover;

  ListedAnime({
    required super.title,
    required super.thumbnail,
    required super.link,
    required this.sources,
    required this.ids,
    required this.titles,
    required this.isFinished,
    required this.updated,
    required this.label,
    this.cover,
  });

  /// Whether the anime still has to be found on AnimeWorld.
  bool get isOnlyOnline => link.isEmpty;
}

/// What the episode of a saved anime says to the user.
String episodeLabel(String? episode) =>
    episode == null || episode == '-' || episode == '0'
    ? 'Da iniziare'
    : 'Episodio $episode';

/// Puts together the anime on the device and those in the [online] lists. The ones
/// with the same IDs become one, with all its [ListedAnime.sources].
///
/// [idsOf] has the IDs of the saved anime. The subbed and the dubbed
/// versions of an anime have the same IDs, and stay apart if both are saved.
List<ListedAnime> mergeLists(
  List<AnimeDatabase> saved,
  Map<AnimeSource, List<TrackedAnime>> online,
  Map<String, MediaIds> idsOf,
) {
  final groups = <Map<AnimeSource, TrackedAnime>>[];
  for (final MapEntry(key: source, value: list) in online.entries) {
    for (final anime in list) {
      final group = groups
          .where(
            (group) =>
                !group.containsKey(source) &&
                group.values.any((other) => other.ids.matches(anime.ids)),
          )
          .firstOrNull;
      group == null ? groups.add({source: anime}) : group[source] = anime;
    }
  }

  final result = <ListedAnime>[];
  final matched = <Map<AnimeSource, TrackedAnime>>{};
  for (final anime in saved) {
    final ids = idsOf[anime.animeID] ?? const MediaIds();
    final group = groups
        .where((group) => group.values.any((other) => other.ids.matches(ids)))
        .firstOrNull;
    if (group != null) matched.add(group);
    result.add(_merge(anime, group ?? const {}, ids));
  }
  for (final group in groups) {
    if (!matched.contains(group)) {
      result.add(_merge(null, group, _idsOf(group.values)));
    }
  }
  return result;
}

MediaIds _idsOf(Iterable<TrackedAnime> group) => MediaIds(
  anilist: group.map((anime) => anime.ids.anilist).nonNulls.firstOrNull,
  myAnimeList: group.map((anime) => anime.ids.myAnimeList).nonNulls.firstOrNull,
);

ListedAnime _merge(
  AnimeDatabase? saved,
  Map<AnimeSource, TrackedAnime> online,
  MediaIds ids,
) {
  final tracked = online.values;
  final first = tracked.firstOrNull;
  final watched = tracked.fold(
    0,
    (most, anime) => anime.watched > most ? anime.watched : most,
  );
  final savedEpisode = saved?.currentEpisode;
  // The furthest of the two.
  final episode = watched > (episodeNumber(savedEpisode ?? '') ?? 0)
      ? '$watched'
      : savedEpisode;
  final isDropped =
      saved == null &&
      tracked.every((anime) => anime.status == TrackingStatus.dropped);
  return ListedAnime(
    title: saved?.title ?? first!.titles.first,
    thumbnail: saved?.imgUrl ?? first!.image,
    link: saved?.animeUrl ?? '',
    sources: {if (saved != null) AnimeSource.local, ...online.keys},
    ids: ids,
    titles: {for (final anime in tracked) ...anime.titles}.toList(),
    isFinished:
        isDropped ||
        (saved?.userFinishedToWatch ?? false) ||
        tracked.any((anime) => anime.status == TrackingStatus.completed),
    updated: [
      if (saved != null)
        DateTime.tryParse(saved.time) ?? DateTime.fromMillisecondsSinceEpoch(0),
      for (final anime in tracked) anime.updated,
    ].reduce((a, b) => a.isAfter(b) ? a : b),
    cover: tracked
        .map((anime) => anime.image)
        .where((image) => image.isNotEmpty)
        .firstOrNull,
    label: isDropped ? 'Abbandonato' : episodeLabel(episode),
  );
}
