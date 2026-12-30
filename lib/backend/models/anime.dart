import 'package:miru_anime/backend/database/anime_saved.dart';

class Anime {
  final String thumbnail;
  final String title;
  final String link;
  final String? rank;
  final String? info;

  final bool isDubbed;

  /// The plot, that the site gives only for the recommended anime.
  final String? description;

  Anime({
    required this.thumbnail,
    required this.title,
    required this.link,
    this.rank,
    this.info,
    this.description,
    this.isDubbed = false,
  });

  factory Anime.fromDatabase(AnimeDatabase db) {
    return Anime(
      thumbnail: db.imgUrl,
      title: db.title,
      link: db.animeUrl,
      info: db.currentEpisode,
    );
  }
}
