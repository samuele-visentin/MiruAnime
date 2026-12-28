import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// A field to search a title.
///
/// With a remote control the keyboard opens only when the field is pressed, so
/// that it can also be passed over.
class SearchField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final bool autofocus;

  const SearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    this.autofocus = false,
  });

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _field = FocusNode();
  late final _text = FocusNode(skipTraversal: true, onKeyEvent: _onKeyEvent);

  /// Up and down leave the field instead of moving the cursor.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => TraversalDirection.up,
      LogicalKeyboardKey.arrowDown => TraversalDirection.down,
      _ => null,
    };
    if (direction == null || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    node.focusInDirection(direction);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _field.dispose();
    _text.dispose();
    super.dispose();
  }

  void _submit(String text) {
    widget.onSubmitted(text);
    // From here a remote control goes down to the results.
    if (FormFactor.of(context).isTv) _field.requestFocus();
  }

  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.texts.titleMedium!.copyWith(
      color: colors.onInverseSurface,
    );
    return Pressable.outlined(
      onTap: _text.requestFocus,
      focusNode: _field,
      autofocus: widget.autofocus,
      radius: 16,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: colors.onInverseSurface),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _text,
                style: style,
                autocorrect: false,
                cursorColor: colors.inversePrimary,
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.sentences,
                onChanged: widget.onChanged,
                onSubmitted: _submit,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Cerca un titolo',
                  hintStyle: style.copyWith(
                    color: colors.onInverseSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: widget.controller,
              builder: (_, value, _) => value.text.isEmpty
                  ? const SizedBox(width: 16)
                  : IconButton(
                      onPressed: _clear,
                      tooltip: 'Cancella',
                      color: colors.onInverseSurface,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
