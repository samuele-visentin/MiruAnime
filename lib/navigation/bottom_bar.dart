import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/widgets/glass.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/sliding_tabs.dart';
import 'package:provider/provider.dart';

/// The bar that floats at the bottom of the main pages on phones, with the
/// search apart.
class AppBottomBar extends StatelessWidget {
  static const _height = 64.0;
  static const _margin = 16.0;
  static const _padding = 5.0;

  const AppBottomBar({super.key});

  /// The space that a page has to leave free at its end.
  static double spaceOf(BuildContext context) =>
      _height + _bottomMargin(context) + 20;

  static double _bottomMargin(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return inset > _margin ? inset : _margin;
  }

  @override
  Widget build(BuildContext context) {
    final background = context.colors.surface;
    return DecoratedBox(
      // The content of the page fades under the bar.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [background.withValues(alpha: 0), background],
          stops: const [0, 0.8],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          _margin,
          _margin,
          _margin,
          _bottomMargin(context),
        ),
        child: const Row(
          children: [
            Expanded(child: _MainTabs()),
            SizedBox(width: 10),
            SizedBox.square(dimension: _height, child: _Search()),
          ],
        ),
      ),
    );
  }
}

/// The tabs are over the glass, because on iOS their lens goes out of it.
class _MainTabs extends StatelessWidget {
  static const _tabs = [AppTab.home, AppTab.list, AppTab.settings];
  const _MainTabs();

  @override
  Widget build(BuildContext context) {
    final current = context.watch<CurrentTab>();
    final selected = _tabs.indexOf(current.value);
    return SizedBox(
      height: AppBottomBar._height,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          const _BarGlass(),
          Padding(
            padding: const EdgeInsets.all(AppBottomBar._padding),
            child: SlidingTabs(
              count: _tabs.length,
              selected: selected < 0 ? null : selected,
              onSelected: (index) => openTab(context, current, _tabs[index]),
              labelOf: (index) => _tabs[index].label,
              itemBuilder: (index, {required isSelected}) =>
                  _ItemContent(tab: _tabs[index], isSelected: isSelected),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarGlass extends StatelessWidget {
  final Widget child;
  const _BarGlass({this.child = const SizedBox.expand()});

  @override
  Widget build(BuildContext context) => Glass(
    borderRadius: BorderRadius.circular(AppBottomBar._height / 2),
    child: child,
  );
}

class _Search extends StatelessWidget {
  static const _tab = AppTab.explore;
  const _Search();

  @override
  Widget build(BuildContext context) {
    final current = context.watch<CurrentTab>();
    final isSelected = current.value == _tab;
    return _BarGlass(
      child: Padding(
        padding: const EdgeInsets.all(AppBottomBar._padding),
        child: Pressable.outlined(
          onTap: () => openTab(context, current, _tab),
          isSelected: isSelected,
          semanticLabel: _tab.label,
          radius: 27,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: context.colors.inverseSurface.withValues(
                alpha: isSelected ? 1 : 0,
              ),
              borderRadius: BorderRadius.circular(27),
            ),
            child: _ItemContent(
              tab: _tab,
              isSelected: isSelected,
              showsLabel: false,
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemContent extends StatelessWidget {
  final AppTab tab;
  final bool isSelected;
  final bool showsLabel;
  const _ItemContent({
    required this.tab,
    required this.isSelected,
    this.showsLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isSelected ? colors.inversePrimary : colors.onSurface;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(isSelected ? tab.selectedIcon : tab.icon, color: color, size: 23),
        if (showsLabel)
          Text(
            tab.label,
            style: context.texts.labelSmall!.copyWith(color: color),
            // The bar can't grow with the text.
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.2),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
