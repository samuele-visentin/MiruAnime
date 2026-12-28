import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/episode_actions.dart';
import 'package:miru_anime/widgets/app_button.dart';

/// Puts over [child] a button that changes the server of the videos, only if there
/// is more than one.
class WithServerButton extends StatefulWidget {
  final AnimeDetails details;
  final Widget child;
  const WithServerButton({
    super.key,
    required this.details,
    required this.child,
  });

  @override
  State<WithServerButton> createState() => _WithServerButtonState();
}

class _WithServerButtonState extends State<WithServerButton> {
  static const _spacing = 12.0;

  final _button = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void dispose() {
    _button.dispose();
    super.dispose();
  }

  /// The button is over the content, so going down with a remote control may not
  /// find it: it comes after the last element.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent ||
        event.logicalKey != LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus;
    // The fields use the arrows for their text.
    if (focused == null || focused.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }
    if (focused.focusInDirection(TraversalDirection.down)) {
      return KeyEventResult.handled;
    }
    final button = _button.traversalDescendants.firstOrNull;
    if (button == null) return KeyEventResult.ignored;
    button.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final WithServerButton(:details, :child) = widget;
    final server = details.server;
    final isVisible = server != null && details.servers.length > 1;
    final media = MediaQuery.of(context);
    final padding = context.pagePadding;
    return Stack(
      children: [
        MediaQuery(
          // At the end of the page, the content is all above the button.
          data: media.copyWith(
            padding:
                media.padding +
                EdgeInsets.only(
                  bottom: isVisible ? AppButton.height + _spacing : 0,
                ),
          ),
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _onKeyEvent,
            child: child,
          ),
        ),
        if (isVisible)
          Positioned(
            left: padding.left,
            right: padding.right,
            bottom: padding.bottom,
            child: Focus(
              focusNode: _button,
              child: Align(
                alignment: Alignment.centerRight,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: AppButton(
                    icon: Icons.dns_outlined,
                    label: 'Server: ${server.name.label}',
                    style: AppButtonStyle.light,
                    onTap: () => details.chooseServer(context),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
