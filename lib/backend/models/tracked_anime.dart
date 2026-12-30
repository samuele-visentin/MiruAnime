/// Where the user keeps an anime.
enum AnimeSource {
  local('Locale'),
  anilist('AniList'),
  myAnimeList('MyAnimeList');

  final String label;
  const AnimeSource(this.label);
}

enum TrackingStatus { current, planning, paused, dropped, completed }

/// The IDs of an anime on the sites that keep the lists of the users.
class MediaIds {
  final int? anilist;
  final int? myAnimeList;
  const MediaIds({this.anilist, this.myAnimeList});

  bool get isEmpty => anilist == null && myAnimeList == null;

  /// Whether both are of the same anime.
  bool matches(MediaIds other) =>
      anilist != null && anilist == other.anilist ||
      myAnimeList != null && myAnimeList == other.myAnimeList;
}

/// An anime in the list of the user on a site.
class TrackedAnime {
  final MediaIds ids;

  /// The first one is shown, the others help to find the anime.
  final List<String> titles;
  final String image;
  final TrackingStatus status;

  /// How many episodes the user has watched.
  final int watched;
  final DateTime updated;

  const TrackedAnime({
    required this.ids,
    required this.titles,
    required this.image,
    required this.status,
    required this.watched,
    required this.updated,
  });

  TrackedAnime withProgress(int watched, TrackingStatus status) => TrackedAnime(
    ids: ids,
    titles: titles,
    image: image,
    status: status,
    watched: watched,
    updated: DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'anilist': ids.anilist,
    'mal': ids.myAnimeList,
    'titles': titles,
    'image': image,
    'status': status.name,
    'watched': watched,
    'updated': updated.millisecondsSinceEpoch,
  };

  factory TrackedAnime.fromJson(Map<String, dynamic> json) => TrackedAnime(
    ids: MediaIds(anilist: json['anilist'], myAnimeList: json['mal']),
    titles: List<String>.from(json['titles']),
    image: json['image'],
    status: TrackingStatus.values.byName(json['status']),
    watched: json['watched'],
    updated: DateTime.fromMillisecondsSinceEpoch(json['updated']),
  );
}

/// An anime found on AnimeWorld, that has the subbed and the dubbed versions apart.
class CatalogueAnime {
  final String animeID;
  final String title;
  final String link;
  final MediaIds ids;

  /// The poster, or empty.
  final String image;
  final bool isDubbed;
  final String? year;

  /// Null if the site doesn't know it.
  final int? episodes;

  const CatalogueAnime({
    required this.animeID,
    required this.title,
    required this.link,
    required this.ids,
    this.image = '',
    this.isDubbed = false,
    this.year,
    this.episodes,
  });
}
