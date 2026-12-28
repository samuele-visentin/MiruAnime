import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/widgets/default_error_page.dart';

/// Loads something from the site, and lets the user try again if it fails.
class FutureContent<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget loading;
  final Widget Function(T data) builder;

  const FutureContent({
    super.key,
    required this.load,
    required this.loading,
    required this.builder,
  });

  @override
  State<FutureContent<T>> createState() => _FutureContentState<T>();
}

class _FutureContentState<T> extends State<FutureContent<T>> {
  late Future<T> _future = widget.load();

  void _retry() => setState(() {
    _future = widget.load();
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return widget.loading;
      }
      return snapshot.hasError
          ? DefaultErrorPage(error: '${snapshot.error}', onRetry: _retry)
          : widget.builder(snapshot.requireData);
    },
  );
}
