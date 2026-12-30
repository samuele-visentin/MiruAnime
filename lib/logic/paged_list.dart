import 'package:flutter/foundation.dart';

/// Loads a page, numbered from 1, and tells which one is the last.
typedef PageLoader<T> = Future<({List<T> items, int maxPage})> Function(
  int page,
);

/// The state of a list that is loaded one page at a time.
///
/// A failed request never loses the items already loaded, and can be repeated.
class PagedList<T> extends ChangeNotifier {
  final PageLoader<T> _loadPage;

  PagedList(this._loadPage);

  List<T> _items = [];
  int _page = 0;
  int _maxPage = 1;
  int _requestedPage = 1;
  bool _isLoading = false;
  Object? _error;
  bool _disposed = false;

  /// Changes at every refresh, to recognize the answers to older requests.
  int _generation = 0;

  List<T> get items => _items;

  /// The last page loaded, or 0 if there is none.
  int get page => _page;
  bool get hasMore => _page < _maxPage;
  bool get isLoading => _isLoading;

  /// The error of the last request, or null if it succeeded.
  Object? get error => _error;

  /// Loads the list from the start. The current items are kept until the new
  /// ones arrive.
  Future<void> refresh() {
    _generation++;
    return _load(1);
  }

  /// Loads the list from the start, without keeping the current items: they are
  /// of another list.
  Future<void> reset() {
    _items = [];
    _page = 0;
    _maxPage = 1;
    return refresh();
  }

  /// Loads the next page, unless there is none or a request is in progress.
  Future<void> loadMore() async {
    if (_isLoading || !hasMore) return;
    await _load(_page + 1);
  }

  /// Repeats the last request, if it failed.
  Future<void> retry() async {
    if (_error != null) await _load(_requestedPage);
  }

  Future<void> _load(int page) async {
    final generation = _generation;
    _requestedPage = page;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _loadPage(page);
      if (_disposed || generation != _generation) return;
      _items = page == 1 ? result.items : [..._items, ...result.items];
      _page = page;
      _maxPage = result.maxPage;
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _error = error;
    }
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
