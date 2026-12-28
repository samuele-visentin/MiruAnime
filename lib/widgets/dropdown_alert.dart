import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// A dialog with the look of the app.
class AppDialog extends StatelessWidget {
  final String title;
  final Widget child;
  final String closeLabel;

  /// Whether the button that closes the dialog has the focus at the start.
  final bool autofocusClose;

  const AppDialog({
    super.key,
    required this.title,
    required this.child,
    this.closeLabel = 'Chiudi',
    this.autofocusClose = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      backgroundColor: colors.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outline),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      title: Text(title, style: context.texts.titleLarge),
      content: SizedBox(width: 360, child: child),
      actions: [
        Pressable.outlined(
          onTap: () => Navigator.of(context).pop(),
          autofocus: autofocusClose,
          radius: 12,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Text(
              closeLabel,
              style: context.texts.labelLarge!.copyWith(
                color: colors.secondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A line of an [AppDialog] that can be pressed.
class DialogOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool? isSelected;
  final bool autofocus;
  final VoidCallback onTap;

  const DialogOption({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.isSelected,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      // Leaves space for the focus.
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Pressable.outlined(
        onTap: onTap,
        isSelected: isSelected,
        autofocus: autofocus,
        radius: 12,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ?? true
                    ? colors.secondary
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: context.texts.titleMedium)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dialog to choose one or more of [options].
class DropdownAlert<T> extends StatefulWidget {
  final String label;
  final List<T> options;
  final String Function(T option) labelOf;
  final Set<T> selected;

  /// Whether only one option can be selected.
  final bool singleChoice;
  final ValueChanged<Set<T>> onChanged;

  const DropdownAlert({
    super.key,
    required this.label,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
    this.singleChoice = false,
  });

  @override
  State<DropdownAlert<T>> createState() => _DropdownAlertState<T>();
}

class _DropdownAlertState<T> extends State<DropdownAlert<T>> {
  late Set<T> _selected = {...widget.selected};

  String get _title => switch (_selected.length) {
    0 when widget.singleChoice => widget.label,
    0 => '${widget.label} · Tutti',
    1 => '${widget.label} · ${widget.labelOf(_selected.single)}',
    final count => '${widget.label} · $count selezionati',
  };

  void _select(T option) {
    setState(() {
      if (widget.singleChoice) {
        _selected = {option};
      } else if (!_selected.remove(option)) {
        _selected = {..._selected, option};
      }
    });
    widget.onChanged({..._selected});
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: _title,
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: widget.options.length,
        itemBuilder: (_, index) {
          final option = widget.options[index];
          final isSelected = _selected.contains(option);
          return DialogOption(
            label: widget.labelOf(option),
            icon: switch ((widget.singleChoice, isSelected)) {
              (true, true) => Icons.radio_button_checked_rounded,
              (true, false) => Icons.radio_button_unchecked_rounded,
              (false, true) => Icons.check_box_rounded,
              (false, false) => Icons.check_box_outline_blank_rounded,
            },
            isSelected: isSelected,
            autofocus: index == 0,
            onTap: () => _select(option),
          );
        },
      ),
    );
  }
}
