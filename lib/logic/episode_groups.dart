import 'package:miru_anime/backend/models/server.dart';

/// How many episodes there are in a group. The anime with fewer aren't divided.
const episodesPerGroup = 50;

/// Some episodes in a row of an anime that has many.
class EpisodeGroup {
  final List<AnimeWorldEpisode> episodes;
  const EpisodeGroup(this.episodes);

  /// Such as "51–100", with the episodes that are really there.
  String get label {
    final first = episodes.first.title.split('-').first.trim();
    final last = episodes.last.title.split('-').last.trim();
    return first == last ? first : '$first–$last';
  }
}

/// Divides [episodes] by their number: 1–50, 51–100...
///
/// The numbers that are missing, or such as "12.5", don't move the others to
/// another group. The episodes without a number stay with the one before them.
List<EpisodeGroup> groupEpisodes(
  List<AnimeWorldEpisode> episodes, {
  int size = episodesPerGroup,
}) {
  if (episodes.length <= size) {
    return [if (episodes.isNotEmpty) EpisodeGroup(episodes)];
  }
  final groups = <EpisodeGroup>[];
  int? current;
  for (final episode in episodes) {
    final number = _firstNumber(episode.title);
    final index = number == null
        ? current ?? 0
        : number < 1
        ? 0
        : (number.floor() - 1) ~/ size;
    if (groups.isEmpty || index != current) {
      groups.add(EpisodeGroup([episode]));
    } else {
      groups.last.episodes.add(episode);
    }
    current = index;
  }
  return groups;
}

double? _firstNumber(String title) =>
    double.tryParse(title.split('-').first.trim().replaceAll(',', '.'));
