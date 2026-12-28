import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';

class AppRefreshIndicator extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const AppRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    backgroundColor: context.colors.surfaceContainer,
    color: context.colors.onSurface,
    edgeOffset: MediaQuery.paddingOf(context).top,
    onRefresh: onRefresh,
    child: child,
  );
}
