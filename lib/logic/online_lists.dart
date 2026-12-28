import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/account/account_session.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/myanimelist/myanimelist.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A site with a list of the user.
class ListSite {
  final AnimeSource source;
  final bool Function() isLogged;
  final Future<List<TrackedAnime>> Function() load;
  const ListSite({
    required this.source,
    required this.isLogged,
    required this.load,
  });
}

/// The lists of the user on AniList and MyAnimeList.
///
/// They are only read here. The last ones are kept on the device, to have
/// something to show without a connection.
class OnlineLists extends ChangeNotifier {
  static var shared = OnlineLists();

  static const _prefix = 'tracked/';

  /// How long a list is good before it is asked again.
  static const _validity = Duration(minutes: 2);

  final List<ListSite> _sites;
  OnlineLists({List<ListSite>? sites})
    : _sites =
          sites ??
          [
            ListSite(
              source: AnimeSource.anilist,
              isLogged: () => Anilist.isLogged,
              load: () => Anilist().getUserList(),
            ),
            ListSite(
              source: AnimeSource.myAnimeList,
              isLogged: () => MyAnimeList.isLogged,
              load: () => MyAnimeList().getUserList(),
            ),
          ];

  final _lists = <AnimeSource, List<TrackedAnime>>{};
  final _errors = <AnimeSource, String>{};
  final _loadedAt = <AnimeSource, DateTime>{};
  Future<void>? _refreshing;

  /// The lists of the sites where the user is logged in.
  Map<AnimeSource, List<TrackedAnime>> get lists => {
    for (final site in _sites)
      if (site.isLogged()) site.source: _lists[site.source] ?? const [],
  };

  /// Why a list isn't up to date, with a message for the user.
  List<String> get errors => _errors.values.toList();
  bool get isRefreshing => _refreshing != null;

  /// The anime with these [ids], by site.
  Map<AnimeSource, TrackedAnime> find(MediaIds ids) => {
    for (final MapEntry(key: source, value: list) in lists.entries)
      source: ?list.where((anime) => anime.ids.matches(ids)).firstOrNull,
  };

  /// Reads again the lists that are old, or all of them if [isForced].
  /// It never throws: see [errors].
  Future<void> refresh({bool isForced = false}) {
    final hadContent = _hasContent;
    return _refreshing ??= _refresh(isForced).whenComplete(() {
      _refreshing = null;
      if (hadContent || _hasContent) notifyListeners();
    });
  }

  bool get _hasContent => _lists.isNotEmpty || _errors.isNotEmpty;

  Future<void> _refresh(bool isForced) async {
    await Future.wait([
      for (final site in _sites)
        if (site.isLogged()) _load(site, isForced) else _forget(site.source),
    ]);
  }

  Future<void> _load(ListSite site, bool isForced) async {
    final source = site.source;
    if (!_lists.containsKey(source)) {
      if (await _read(source) case final saved?) {
        _lists[source] = saved;
        notifyListeners();
      }
    }
    final loadedAt = _loadedAt[source];
    if (!isForced &&
        loadedAt != null &&
        DateTime.now().difference(loadedAt) < _validity) {
      return;
    }
    try {
      final list = await site.load();
      // The user may have logged out in the meantime.
      if (!site.isLogged()) return;
      _lists[source] = list;
      _loadedAt[source] = DateTime.now();
      _errors.remove(source);
      await _write(source, list);
    } catch (error) {
      _errors[source] = switch (error) {
        AccountException(:final message) => message,
        DioException(response: null) =>
          '${source.label} non risponde: controlla la connessione',
        _ => 'La lista di ${source.label} non si è aggiornata',
      };
    }
  }

  /// The user has logged out. If it was because the access expired, the message
  /// stays until the next time.
  Future<void> _forget(AnimeSource source) async {
    if (_lists.remove(source) == null) _errors.remove(source);
    _loadedAt.remove(source);
    (await SharedPreferences.getInstance()).remove('$_prefix${source.name}');
  }

  /// Takes note that the app has sent the progress of the anime with these [ids].
  void record(MediaIds ids, int watched, {required bool isCompleted}) {
    var hasChanged = false;
    for (final list in _lists.values) {
      final index = list.indexWhere((anime) => anime.ids.matches(ids));
      if (index < 0) continue;
      hasChanged = true;
      list[index] = list[index].withProgress(
        watched,
        isCompleted ? TrackingStatus.completed : TrackingStatus.current,
      );
    }
    if (hasChanged) notifyListeners();
  }

  /// Makes the next [refresh] read the lists again.
  void invalidate() => _loadedAt.clear();

  /// Forgets what is on the device.
  Future<void> clear() async {
    _lists.clear();
    _errors.clear();
    invalidate();
    final prefs = await SharedPreferences.getInstance();
    for (final site in _sites) {
      await prefs.remove('$_prefix${site.source.name}');
    }
    notifyListeners();
  }

  static Future<List<TrackedAnime>?> _read(AnimeSource source) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final json = jsonDecode(prefs.getString('$_prefix${source.name}') ?? '');
      return [for (final anime in json) TrackedAnime.fromJson(anime)];
    } catch (_) {
      // There is none, or it is of another version of the app.
      return null;
    }
  }

  static Future<void> _write(
    AnimeSource source,
    List<TrackedAnime> list,
  ) async => (await SharedPreferences.getInstance()).setString(
    '$_prefix${source.name}',
    jsonEncode(list),
  );
}
