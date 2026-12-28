import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:miru_anime/backend/models/anime.dart';

/// Searches anime while the user is typing.
class AnimeSearch extends ChangeNotifier {
  static final _spaces = RegExp(r'\s+');

  final Future<List<Anime>> Function(String title) _search;
  final Duration delay;

  AnimeSearch(
    this._search, {
    this.delay = const Duration(milliseconds: 450),
    List<Anime>? initialResults,
  }) : _results = initialResults;

  Timer? _timer;
  String _title = '';
  List<Anime>? _results;
  Object? _error;
  bool _isLoading = false;
  bool _disposed = false;

  /// The results of the last search, or null if nothing has been searched yet.
  List<Anime>? get results => _results;
  Object? get error => _error;
  bool get isLoading => _isLoading;

  /// Searches [text] once the user has stopped typing.
  void onChanged(String text) {
    _timer?.cancel();
    if (_normalize(text).isEmpty) return;
    _timer = Timer(delay, () => submit(text));
  }

  /// Searches [text] now, unless its results are already there or coming.
  Future<void> submit(String text) async {
    _timer?.cancel();
    final title = _normalize(text);
    if (title.isEmpty || (title == _title && _error == null)) return;
    _title = title;
    _isLoading = true;
    _error = null;
    notifyListeners();

    List<Anime>? results;
    Object? error;
    try {
      results = await _search(title);
    } catch (e) {
      error = e;
    }
    // The user has closed the page or searched something else in the meantime.
    if (_disposed || title != _title) return;
    _results = results ?? _results;
    _error = error;
    _isLoading = false;
    notifyListeners();
  }

  static String _normalize(String text) => text.trim().replaceAll(_spaces, ' ');

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
