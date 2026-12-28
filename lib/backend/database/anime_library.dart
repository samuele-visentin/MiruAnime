import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/store.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/objectbox.g.dart';

/// The anime saved by the user on the device.
class AnimeLibrary {
  static const _noEpisode = '-';

  final Box<AnimeDatabase> _box;

  AnimeLibrary({Store? store})
    : _box = (store ?? ObjectBox.store).box<AnimeDatabase>();

  /// All the saved anime, updated at every change.
  Stream<List<AnimeDatabase>> watchAll() =>
      _box.query().watch(triggerImmediately: true).map((query) => query.find());

  /// The anime that the user is still watching, the most recent first.
  Stream<List<AnimeDatabase>> watchOngoing() => _box
      .query(AnimeDatabase_.userFinishedToWatch.equals(false))
      .order(AnimeDatabase_.time, flags: Order.descending)
      .watch(triggerImmediately: true)
      .map((query) => query.find());

  /// The saved anime with the given id, or null while it isn't in the library.
  Stream<AnimeDatabase?> watch(String animeID) => _box
      .query(AnimeDatabase_.animeID.equals(animeID))
      .watch(triggerImmediately: true)
      .map((query) => query.findFirst());

  void add(AnimeWorldSpecificAnime anime, {required String url}) {
    if (_find(anime.animeID) != null) return;
    _box.put(_toEntity(anime, url: url));
  }

  Set<String> get savedIDs => {
    for (final anime in _box.getAll()) anime.animeID,
  };

  void removeAll() => _box.removeAll();

  void remove(String animeID) {
    final query = _box.query(AnimeDatabase_.animeID.equals(animeID)).build();
    query.remove();
    query.close();
  }

  /// Saves [episode] as the last one watched. It does nothing if the anime isn't
  /// in the library.
  void markWatched(
    AnimeWorldSpecificAnime anime,
    AnimeWorldEpisode episode, {
    required String url,
  }) {
    final saved = _find(anime.animeID);
    if (saved == null) return;
    _box.put(_toEntity(anime, url: url, id: saved.id, episode: episode));
  }

  AnimeDatabase? _find(String animeID) {
    final query = _box.query(AnimeDatabase_.animeID.equals(animeID)).build();
    final anime = query.findFirst();
    query.close();
    return anime;
  }

  AnimeDatabase _toEntity(
    AnimeWorldSpecificAnime anime, {
    required String url,
    int id = 0,
    AnimeWorldEpisode? episode,
  }) => AnimeDatabase(
    id: id,
    animeID: anime.animeID,
    title: anime.title,
    animeUrl: url,
    imgUrl: anime.image,
    currentEpisode: episode?.title ?? _noEpisode,
    time: DateTime.now().toString(),
    animeIsFinished: anime.state == AnimeState.finish,
    userFinishedToWatch: episode != null && anime.isCompletedBy(episode),
  );
}
