import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/navigation/liquid_tabs.dart';
import 'package:miru_anime/utils/platform.dart';
import 'package:miru_anime/widgets/glass.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:provider/provider.dart';

/// The bar that floats at the bottom of the main pages on phones, with the
/// search apart.
class AppBottomBar extends StatelessWidget {
  static const _height = 64.0;
  static const _margin = 16.0;
  static const _padding = 5.0;
  static const _mainTabs = [AppTab.home, AppTab.list, AppTab.settings];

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
        child: Row(
          children: [
            Expanded(child: context.isIOS ? _liquidGroup() : _group(_mainTabs)),
            const SizedBox(width: 10),
            SizedBox(width: _height, child: _group(const [AppTab.explore])),
          ],
        ),
      ),
    );
  }

  /// The tabs are over the glass, because their lens goes out of it.
  Widget _liquidGroup() => SizedBox(
    height: _height,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Glass(
            borderRadius: BorderRadius.circular(_height / 2),
            child: const SizedBox.expand(),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: LiquidTabs(
              tabs: _mainTabs,
              itemBuilder: (tab, {required isSelected}) =>
                  _ItemContent(tab: tab, isSelected: isSelected),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _group(List<AppTab> tabs) => Glass(
    borderRadius: BorderRadius.circular(_height / 2),
    child: Container(
      height: _height,
      padding: const EdgeInsets.all(_padding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tab in tabs)
            Expanded(
              child: _Item(tab: tab, showsLabel: tabs.length > 1),
            ),
        ],
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  final AppTab tab;
  final bool showsLabel;
  const _Item({required this.tab, required this.showsLabel});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = context.watch<CurrentTab>();
    final isSelected = current.value == tab;
    return Pressable.outlined(
      onTap: () => openTab(context, current, tab),
      isSelected: isSelected,
      semanticLabel: showsLabel ? null : tab.label,
      radius: 27,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: colors.inverseSurface.withValues(alpha: isSelected ? 1 : 0),
          borderRadius: BorderRadius.circular(27),
        ),
        child: _ItemContent(
          tab: tab,
          isSelected: isSelected,
          showsLabel: showsLabel,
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
