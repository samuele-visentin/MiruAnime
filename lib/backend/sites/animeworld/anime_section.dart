import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';

class AnimeSection {
  final String route;
  final String url;
  final String name;

  const AnimeSection._(this.route, this.url, this.name);

  static const ongoing = AnimeSection._(
    '/ongoing',
    AnimeWorldEndPoints.ongoing,
    'In corso',
  );
  static const newAdded = AnimeSection._(
    '/newadded',
    AnimeWorldEndPoints.newest,
    'Nuove aggiunte',
  );
  static const last = AnimeSection._(
    '/lastepisode',
    AnimeWorldEndPoints.last,
    'Ultimi episodi',
  );
  static const anime = AnimeSection._(
    '/anime',
    AnimeWorldEndPoints.anime,
    'Anime',
  );
  static const movie = AnimeSection._(
    '/movie',
    AnimeWorldEndPoints.movies,
    'Movies',
  );
  static const ova = AnimeSection._('/ova', AnimeWorldEndPoints.ova, 'OVA');
  static const ona = AnimeSection._('/ona', AnimeWorldEndPoints.ona, 'ONA');
  static const music = AnimeSection._(
    '/music',
    AnimeWorldEndPoints.music,
    'Music',
  );
  static const special = AnimeSection._(
    '/special',
    AnimeWorldEndPoints.special,
    'Special',
  );

  static const values = [
    ongoing,
    newAdded,
    last,
    anime,
    movie,
    ova,
    ona,
    music,
    special,
  ];
}

class AnimeGenericData {
  final List<Anime> list;
  final int maxPage;

  const AnimeGenericData(this.list, this.maxPage);
}
