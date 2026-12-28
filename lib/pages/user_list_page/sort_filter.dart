import 'package:miru_anime/logic/listed_anime.dart';

enum SortType {
  recent('Più recente'),
  oldest('Più vecchio'),
  az('Alfabetico A-Z'),
  za('Alfabetico Z-A');

  final String label;
  const SortType(this.label);

  /// Returns a sorted copy of [list].
  List<ListedAnime> sort(Iterable<ListedAnime> list) =>
      list.toList()..sort(_compare);

  int _compare(ListedAnime a, ListedAnime b) => switch (this) {
    recent => b.updated.compareTo(a.updated),
    oldest => a.updated.compareTo(b.updated),
    az => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    za => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
  };
}
