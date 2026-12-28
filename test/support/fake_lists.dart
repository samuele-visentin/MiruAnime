import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';

TrackedAnime tracked(
  String title, {
  int? anilist,
  int? mal,
  int watched = 0,
  TrackingStatus status = TrackingStatus.current,
  DateTime? updated,
}) => TrackedAnime(
  ids: MediaIds(anilist: anilist, myAnimeList: mal),
  titles: [title],
  image: '',
  status: status,
  watched: watched,
  updated: updated ?? DateTime(2026),
);

/// A site with the list of the user, that can be changed.
class FakeSite {
  final AnimeSource source;
  List<TrackedAnime> list;
  Object? error;
  var isLogged = true;
  var requests = 0;
  FakeSite(this.source, this.list);

  ListSite get site => ListSite(
    source: source,
    isLogged: () => isLogged,
    load: () async {
      requests++;
      if (error case final error?) throw error;
      return [...list];
    },
  );
}
