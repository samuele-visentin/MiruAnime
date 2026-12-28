import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';

/// An element that can be pressed with a finger, the mouse, the keyboard or a
/// remote control, and that shows when it has the focus.
///
/// Holding the confirmation key down is the same as a long press.
class Pressable extends StatefulWidget {
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Called when the element gets the focus.
  final VoidCallback? onFocus;
  final Widget Function(BuildContext context, bool isFocused) builder;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;

  /// Null if the element can't be selected.
  final bool? isSelected;

  const Pressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.onLongPress,
    this.onFocus,
    this.autofocus = false,
    this.focusNode,
    this.semanticLabel,
    this.isSelected,
  });

  /// Draws the focus around [child].
  Pressable.outlined({
    super.key,
    required this.onTap,
    required Widget child,
    required double radius,
    this.onLongPress,
    this.onFocus,
    this.autofocus = false,
    this.focusNode,
    this.semanticLabel,
    this.isSelected,
  }) : builder = ((_, isFocused) =>
           FocusRing(isVisible: isFocused, radius: radius, child: child));

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  static final _confirmKeys = {
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.gameButtonA,
  };

  static const _revealMargin = 16.0;

  bool _hasFocus = false;

  /// Whether the confirmation key went down on this element, and has not been
  /// used yet.
  bool _isKeyDown = false;

  /// An element that is rebuilt below another page would take the focus from it.
  /// It gets it when that page is closed, if nothing else has it.
  bool get _autofocuses =>
      widget.autofocus && (ModalRoute.isCurrentOf(context) ?? true);

  /// A finger already shows what it touches.
  bool get _showsFocus =>
      _hasFocus &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onHighlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightModeChanged);
    super.dispose();
  }

  void _onHighlightModeChanged(FocusHighlightMode mode) {
    if (_hasFocus) setState(() {});
  }

  void _onFocusChange(bool hasFocus) {
    setState(() => _hasFocus = hasFocus);
    if (hasFocus) {
      widget.onFocus?.call();
      _reveal();
    } else {
      _isKeyDown = false;
    }
  }

  /// The page scrolls enough to show also the line of the focus.
  void _reveal() {
    if (!_showsFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasFocus) return;
      final box = context.findRenderObject()! as RenderBox;
      box.showOnScreen(
        rect: (Offset.zero & box.size).inflate(_revealMargin),
        duration: const Duration(milliseconds: 100),
      );
    });
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    // A field inside this element handles its own keys.
    if (widget.onTap == null ||
        !node.hasPrimaryFocus ||
        !_confirmKeys.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    switch (event) {
      case KeyDownEvent():
        _isKeyDown = true;
      case KeyRepeatEvent():
        if (_isKeyDown && widget.onLongPress != null) {
          _isKeyDown = false;
          widget.onLongPress!();
        }
      case KeyUpEvent():
        if (_isKeyDown) {
          _isKeyDown = false;
          widget.onTap!();
        }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      selected: widget.isSelected,
      child: Focus(
        focusNode: widget.focusNode,
        autofocus: _autofocuses,
        canRequestFocus: widget.onTap != null,
        onFocusChange: _onFocusChange,
        onKeyEvent: _onKeyEvent,
        child: MouseRegion(
          cursor: widget.onTap == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            child: widget.builder(context, _showsFocus),
          ),
        ),
      ),
    );
  }
}

/// A light line around the element that has the focus.
class FocusRing extends StatelessWidget {
  static const _gap = 3.0;
  static const _width = 3.0;

  final bool isVisible;
  final double radius;
  final Widget child;

  const FocusRing({
    super.key,
    required this.isVisible,
    required this.radius,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        child,
        if (isVisible)
          Positioned.fill(
            left: -_gap - _width,
            top: -_gap - _width,
            right: -_gap - _width,
            bottom: -_gap - _width,
            child: IgnorePointer(
              child: DecoratedBox(
                key: const ValueKey('focusRing'),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: context.colors.inverseSurface,
                    width: _width,
                  ),
                  borderRadius: BorderRadius.circular(radius + _gap + _width),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
