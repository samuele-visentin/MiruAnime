import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';

class AnimeSection {
  final String url;
  final String name;

  const AnimeSection._(this.url, this.name);

  static const ongoing = AnimeSection._(
    AnimeWorldEndPoints.ongoing,
    'In corso',
  );
  static const newAdded = AnimeSection._(
    AnimeWorldEndPoints.newest,
    'Nuove aggiunte',
  );
  static const last = AnimeSection._(
    AnimeWorldEndPoints.last,
    'Ultimi episodi',
  );
  static const anime = AnimeSection._(AnimeWorldEndPoints.anime, 'Anime');
  static const movie = AnimeSection._(AnimeWorldEndPoints.movies, 'Movies');
  static const ova = AnimeSection._(AnimeWorldEndPoints.ova, 'OVA');
  static const ona = AnimeSection._(AnimeWorldEndPoints.ona, 'ONA');
  static const music = AnimeSection._(AnimeWorldEndPoints.music, 'Music');
  static const special = AnimeSection._(AnimeWorldEndPoints.special, 'Special');
}

class AnimeGenericData {
  final List<Anime> list;
  final int maxPage;

  const AnimeGenericData(this.list, this.maxPage);
}
