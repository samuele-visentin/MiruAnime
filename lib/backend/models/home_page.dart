import 'package:miru_anime/backend/models/anime.dart';

class AnimeWorldHomePage {
  final List<List<Anime>> topAnime;
  final List<Anime> sliders;
  final List<Anime> all;
  final List<Anime> subITA;
  final List<Anime> dubbed;
  final List<Anime> trending;
  final List<Anime> ongoing;
  final List<Anime> newAdded;
  final List<Anime> upcoming;
  final String upcomingTitle;

  AnimeWorldHomePage({
    required this.topAnime,
    required this.all,
    required this.sliders,
    required this.subITA,
    required this.dubbed,
    required this.trending,
    required this.ongoing,
    required this.newAdded,
    required this.upcoming,
    required this.upcomingTitle,
  });

  static const _maxRecommended = 8;

  /// The anime recommended by the site, that often are only one or two, followed
  /// by the trending ones.
  List<Anime> get recommended {
    final links = <String>{};
    return [
      ...sliders,
      ...trending,
    ].where((anime) => links.add(anime.link)).take(_maxRecommended).toList();
  }

  bool get isEmpty => [
    ...topAnime,
    sliders,
    all,
    subITA,
    dubbed,
    trending,
    ongoing,
    newAdded,
    upcoming,
  ].every((section) => section.isEmpty);
}
