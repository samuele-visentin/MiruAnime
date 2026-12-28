import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/utils/platform.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// Shows an [AppDialog] in the way of the system.
///
/// On iOS, with [isSheet], it comes up from the bottom: it is for a list of
/// choices, while the other dialogs are for a message.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isSheet = false,
}) => switch (context.isIOS) {
  true when isSheet => showCupertinoModalPopup<T>(
    context: context,
    builder: builder,
  ),
  true => showCupertinoDialog<T>(context: context, builder: builder),
  false => showDialog<T>(context: context, builder: builder),
};

bool _isSheet(BuildContext context) =>
    ModalRoute.of(context) is CupertinoModalPopupRoute;

/// A dialog with the look of the app or, on iOS, of the system. It is shown by
/// [showAppDialog].
class AppDialog extends StatelessWidget {
  final String title;
  final String? message;

  /// What can be chosen, under the [message].
  final List<DialogOption> options;

  /// Whether the [options] have still to arrive.
  final bool isLoading;
  final String closeLabel;

  /// Whether the button that closes the dialog has the focus at the start.
  final bool autofocusClose;

  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.options = const [],
    this.isLoading = false,
    this.closeLabel = 'Chiudi',
    this.autofocusClose = false,
  });

  @override
  Widget build(BuildContext context) =>
      context.isIOS ? _buildCupertino(context) : _buildMaterial(context);

  Widget _buildCupertino(BuildContext context) {
    final title = Text(this.title);
    final message = switch (this.message) {
      _ when isLoading => const Padding(
        padding: EdgeInsets.only(top: 16),
        child: CupertinoActivityIndicator(),
      ),
      null => null,
      final message => Text(message),
    };
    final close = DialogOption(
      label: closeLabel,
      isDefault: true,
      onTap: () => Navigator.of(context).pop(),
    );
    return CupertinoTheme(
      // The main color of the app is too dark for a text.
      data: CupertinoTheme.of(context)
          .copyWith(primaryColor: context.colors.secondary),
      child: _isSheet(context)
          ? CupertinoActionSheet(
              title: title,
              message: message,
              actions: options,
              cancelButton: close,
            )
          : CupertinoAlertDialog(
              title: title,
              content: message,
              // The button to close is on the left of another one, and under
              // more of them.
              actions: options.length == 1
                  ? [close, ...options]
                  : [...options, close],
            ),
    );
  }

  Widget _buildMaterial(BuildContext context) {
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
      content: SizedBox(
        width: 360,
        // Not a list view: the focus of a remote control doesn't reach the
        // options that a list has not built yet.
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message case final message?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                  child: Text(message, style: context.texts.bodyMedium),
                ),
              if (isLoading)
                const SizedBox(
                  height: 72,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ...options,
            ],
          ),
        ),
      ),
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

  /// Not shown on iOS, where the selected options have a check mark.
  final IconData? icon;
  final bool? isSelected;
  final bool autofocus;

  /// Whether it is what most users want. Only iOS shows it.
  final bool isDefault;

  /// Whether it removes something. Only iOS shows it.
  final bool isDestructive;
  final VoidCallback onTap;

  const DialogOption({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.isSelected,
    this.autofocus = false,
    this.isDefault = false,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) =>
      context.isIOS ? _buildCupertino(context) : _buildMaterial(context);

  Widget _buildCupertino(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    final child = isSelected == null
        ? text
        : Semantics(
            selected: isSelected,
            child: Row(
              children: [
                // As wide as the check mark, to keep the text in the center.
                const SizedBox(width: 24),
                Expanded(child: text),
                SizedBox(
                  width: 24,
                  child: isSelected!
                      ? Icon(
                          Icons.check_rounded,
                          color: CupertinoTheme.of(context).primaryColor,
                        )
                      : null,
                ),
              ],
            ),
          );
    return _isSheet(context)
        ? CupertinoActionSheetAction(
            isDefaultAction: isDefault,
            isDestructiveAction: isDestructive,
            onPressed: onTap,
            child: child,
          )
        : CupertinoDialogAction(
            isDefaultAction: isDefault,
            isDestructiveAction: isDestructive,
            onPressed: onTap,
            child: child,
          );
  }

  Widget _buildMaterial(BuildContext context) {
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
    // On iOS a sheet closes as soon as there is nothing else to choose.
    if (widget.singleChoice && _isSheet(context)) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: _title,
      options: [
        for (final (index, option) in widget.options.indexed)
          _optionOf(option, autofocus: index == 0),
      ],
    );
  }

  DialogOption _optionOf(T option, {required bool autofocus}) {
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
      autofocus: autofocus,
      onTap: () => _select(option),
    );
  }
}
