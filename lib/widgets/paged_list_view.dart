import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/utils/no_scroll_behavior.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';

/// Shows a [PagedList], loading the next page when the user gets near the end.
class PagedListView<T> extends StatefulWidget {
  final PagedList<T> list;

  /// The controller of the scrollable returned by [builder].
  final ScrollController controller;
  final Widget Function(List<T> items) builder;

  /// Shown until the first page arrives.
  final Widget loading;

  const PagedListView({
    super.key,
    required this.list,
    required this.controller,
    required this.builder,
    required this.loading,
  });

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  static const _distanceFromEnd = 400;

  PagedList<T> get _list => widget.list;

  /// Always the same function, so that the lists don't rebuild for it.
  bool _hasMore() => _list.hasMore;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_loadMoreIfNeeded);
    _list.addListener(_onListChanged);
    _onListChanged();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_loadMoreIfNeeded);
    _list.removeListener(_onListChanged);
    super.dispose();
  }

  /// A page may not be enough to fill the screen, and then it can't be scrolled.
  void _onListChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMoreIfNeeded();
    });
  }

  void _loadMoreIfNeeded() {
    // After an error it is the user who decides when to try again.
    if (_list.error != null || !widget.controller.hasClients) return;
    if (widget.controller.position.extentAfter <= _distanceFromEnd) {
      _list.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _list,
      builder: (context, _) => AppRefreshIndicator(
        onRefresh: _list.refresh,
        child: Column(
          children: [
            Expanded(child: _content()),
            if (_list.page > 0 && _list.error != null) _retryButton(),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    if (_list.page > 0) {
      return ScrollConfiguration(
        behavior: NoScrollBehavior(hasMore: _hasMore),
        child: widget.builder(_list.items),
      );
    }
    final error = _list.error;
    return error == null
        ? widget.loading
        : DefaultErrorPage(error: error.toString(), onRetry: _list.retry);
  }

  Widget _retryButton() => Padding(
    padding: context.pagePadding,
    child: AppButton(
      label: 'Caricamento non riuscito. Riprova',
      icon: Icons.refresh_rounded,
      onTap: _list.retry,
    ),
  );
}
