import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';

/// A genre of anime, as AnimeWorld lists them.
class Genre {
  final String name;
  final String _icon;
  final String _slug;

  const Genre._(this.name, this._icon, this._slug);

  String get iconAsset => 'assets/genres/$_icon.svg';
  String get url => AnimeWorldEndPoints.paged(
    '${AnimeWorldEndPoints.sitePrefixS}genre/$_slug',
  );

  /// In alphabetical order.
  static const values = [
    Genre._('Arti Marziali', 'martial_arts', 'arti-marziali'),
    Genre._('Automobilistico', 'cars', 'veicoli'),
    Genre._('Avventura', 'adventure', 'adventure'),
    Genre._('Azione', 'action', 'action'),
    Genre._('Bambini', 'kids', 'bambini'),
    Genre._('Commedia', 'comedy', 'commedia'),
    Genre._('Demenziale', 'demential', 'dementia'),
    Genre._('Demoni', 'demons', 'demoni'),
    Genre._('Drammatico', 'drama', 'drama'),
    Genre._('Ecchi', 'ecchi', 'ecchi'),
    Genre._('Fantascienza', 'scifi', 'sci-fi'),
    Genre._('Fantasy', 'fantasy', 'fantasy'),
    Genre._('Gioco', 'game', 'game'),
    Genre._('Harem', 'harem', 'harem'),
    Genre._('Hentai', 'hentai', 'hentai'),
    Genre._('Horror', 'horror', 'horror'),
    Genre._('Josei', 'josei', 'josei'),
    Genre._('Magico', 'magic', 'magic'),
    Genre._('Mecha', 'mecha', 'mecha'),
    Genre._('Militare', 'military', 'military'),
    Genre._('Mistero', 'mistery', 'mistery'),
    Genre._('Musical', 'musical', 'music'),
    Genre._('Parodia', 'parody', 'parody'),
    Genre._('Poliziesco', 'crime', 'police'),
    Genre._('Psicologico', 'psychological', 'psychological'),
    Genre._('Romantico', 'romance', 'romance'),
    Genre._('Samurai', 'samurai', 'samurai'),
    Genre._('Scolastico', 'school', 'school'),
    Genre._('Seinen', 'seinen', 'seinen'),
    Genre._('Sentimentale', 'sentimental', 'sentimental'),
    Genre._('Shoujo', 'shoujo', 'shoujo'),
    Genre._('Shoujo Ai', 'shoujo_ai', 'shoujo-ai'),
    Genre._('Shounen', 'shounen', 'shounen'),
    Genre._('Shounen Ai', 'shounen_ai', 'shounen-ai'),
    Genre._('Slice of Life', 'slice_of_life', 'slice-of-life'),
    Genre._('Soprannaturale', 'supernatural', 'supernatural'),
    Genre._('Spazio', 'space', 'space'),
    Genre._('Sports', 'sports', 'sports'),
    Genre._('Storico', 'historical', 'historical'),
    Genre._('Superpoteri', 'superpowers', 'super-power'),
    Genre._('Thriller', 'thriller', 'thriller'),
    Genre._('Vampiri', 'vampires', 'vampire'),
    Genre._('Yaoi', 'yaoi', 'yaoi'),
    Genre._('Yuri', 'yuri', 'yuri'),
  ];
}
