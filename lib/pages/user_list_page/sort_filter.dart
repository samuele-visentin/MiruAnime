import 'package:miru_anime/backend/database/anime_saved.dart';

enum SortType {
  recent('Più recente'),
  oldest('Più vecchio'),
  az('Alfabetico A-Z'),
  za('Alfabetico Z-A');

  final String label;
  const SortType(this.label);

  /// Returns a sorted copy of [list].
  List<AnimeDatabase> sort(Iterable<AnimeDatabase> list) =>
      list.toList()..sort(_compare);

  int _compare(AnimeDatabase a, AnimeDatabase b) => switch (this) {
    recent => b.time.compareTo(a.time),
    oldest => a.time.compareTo(b.time),
    az => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    za => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
  };
}
