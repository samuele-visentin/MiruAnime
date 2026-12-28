import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:provider/provider.dart';

/// Puts the side bar next to [child] on tablets and televisions.
class WithSideBar extends StatelessWidget {
  final Widget child;
  const WithSideBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => switch (FormFactor.of(context)) {
    FormFactor.phone => child,
    FormFactor.tablet => Row(
      children: [
        const _TabletSideBar(),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeLeft: true,
            child: child,
          ),
        ),
      ],
    ),
    FormFactor.tv => _WithTvSideBar(child: child),
  };
}

/// On television the bar opens over the page, that doesn't move.
class _WithTvSideBar extends StatefulWidget {
  final Widget child;
  const _WithTvSideBar({required this.child});

  @override
  State<_WithTvSideBar> createState() => _WithTvSideBarState();
}

class _WithTvSideBarState extends State<_WithTvSideBar> {
  /// The edges that some televisions cut.
  static const _overscan = 15.0;

  final _page = FocusNode(canRequestFocus: false, skipTraversal: true);

  /// Where the user was in the page before going to the bar.
  FocusNode? _lastFocused;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    _page.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_page.hasFocus) _lastFocused = FocusManager.instance.primaryFocus;
  }

  bool _returnToPage() {
    final node = _lastFocused;
    if (node == null || node.context == null || !node.canRequestFocus) {
      return false;
    }
    node.requestFocus();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: media.copyWith(
              padding: const EdgeInsets.fromLTRB(
                _TvSideBar.closedWidth,
                _overscan,
                0,
                _overscan,
              ),
            ),
            child: Focus(focusNode: _page, child: widget.child),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: _TvSideBar(onExit: _returnToPage),
        ),
      ],
    );
  }
}

class _TabletSideBar extends StatelessWidget {
  const _TabletSideBar();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(right: BorderSide(color: colors.outline)),
      ),
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: 104,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                children: [
                  for (final tab in AppTab.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: _TabletItem(tab),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabletItem extends StatelessWidget {
  final AppTab tab;
  const _TabletItem(this.tab);

  @override
  Widget build(BuildContext context) {
    final style = _ItemStyle.of(context, tab);
    return Pressable.outlined(
      onTap: style.open,
      isSelected: style.isSelected,
      radius: 16,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 72),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(style.icon, color: style.foreground, size: 25),
            const SizedBox(height: 4),
            Text(
              tab.label,
              textAlign: TextAlign.center,
              style: context.texts.labelMedium!.copyWith(
                color: style.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows only the icons, until it gets the focus.
class _TvSideBar extends StatefulWidget {
  static const closedWidth = 78.0;
  static const openWidth = 204.0;
  static const _leftMargin = 33.0;

  /// Goes back to the page, or returns false if it doesn't know where.
  final bool Function() onExit;
  const _TvSideBar({required this.onExit});

  @override
  State<_TvSideBar> createState() => _TvSideBarState();
}

class _TvSideBarState extends State<_TvSideBar> {
  final _nodes = {for (final tab in AppTab.values) tab: FocusNode()};
  bool _isOpen = false;
  AppTab? _current;

  static const _itemPadding = 12.0;
  static const _labelWidth =
      _TvSideBar.openWidth - _TvSideBar._leftMargin - _itemPadding * 2;

  /// The page that had the focus is hidden when the user goes back to the home, and
  /// something always has to have it.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = context.watch<CurrentTab>().value;
    final hasChanged = _current != null && _current != current;
    _current = current;
    if (!hasChanged || _isOpen) return;
    // After the hidden page has left it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (ModalRoute.isCurrentOf(context) ?? true)) {
        _nodes[current]!.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _onFocusChange(bool hasFocus) {
    if (hasFocus == _isOpen) return;
    setState(() => _isOpen = hasFocus);
    // Wherever the user comes from, the bar starts from the current page.
    if (hasFocus) _nodes[context.read<CurrentTab>().value]!.requestFocus();
  }

  /// Up and down never leave the bar.
  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      return event is KeyDownEvent && widget.onExit()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    if (event is! KeyUpEvent) {
      final nodes = _nodes.values.toList();
      final next = nodes.indexWhere((node) => node.hasFocus) + step;
      if (next >= 0 && next < nodes.length) nodes[next].requestFocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _onFocusChange,
      onKeyEvent: _onKeyEvent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: _isOpen ? _TvSideBar.openWidth : _TvSideBar.closedWidth,
        padding: const EdgeInsets.only(left: _TvSideBar._leftMargin),
        decoration: BoxDecoration(
          color: _isOpen ? colors.surface : colors.surface.withValues(alpha: 0),
          boxShadow: [
            if (_isOpen)
              BoxShadow(
                color: colors.surface,
                blurRadius: 40,
                spreadRadius: 16,
              ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final tab in AppTab.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: _item(context, tab),
              ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, AppTab tab) {
    final style = _ItemStyle.of(context, tab);
    return Pressable.outlined(
      onTap: style.open,
      focusNode: _nodes[tab],
      isSelected: style.isSelected,
      semanticLabel: _isOpen ? null : tab.label,
      radius: 14,
      child: Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: _itemPadding),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(14),
        ),
        // The label is cut, not squeezed, while the bar opens.
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: _labelWidth,
          maxWidth: _labelWidth,
          child: Row(
            children: [
              Icon(style.icon, color: style.foreground, size: 21),
              if (_isOpen) ...[
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: context.texts.titleMedium!.copyWith(
                      color: style.foreground,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemStyle {
  final bool isSelected;
  final Color? background;
  final Color foreground;
  final IconData icon;
  final VoidCallback open;

  _ItemStyle.of(BuildContext context, AppTab tab)
    : this._(context, context.watch<CurrentTab>(), tab);

  _ItemStyle._(BuildContext context, CurrentTab current, AppTab tab)
    : isSelected = current.value == tab,
      background = current.value == tab ? context.colors.inverseSurface : null,
      foreground = current.value == tab
          ? context.colors.inversePrimary
          : context.colors.onSurface,
      icon = current.value == tab ? tab.selectedIcon : tab.icon,
      open = (() => openTab(context, current, tab));
}
