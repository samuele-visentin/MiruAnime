import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/app_colors.dart';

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

  void _select(Set<T> selected) {
    setState(() => _selected = selected);
    widget.onChanged(selected);
  }

  @override
  Widget build(context) {
    final accent = Theme.of(context).colorScheme.secondaryContainer;
    final alphaAccent = Theme.of(context).colorScheme.secondaryContainer
        .withAlpha(70);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 100),
      child: AlertDialog(
        clipBehavior: Clip.hardEdge,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        backgroundColor: AppColors.white,
        contentPadding: const EdgeInsets.only(left: 24, right: 24, top: 20),
        title: Text(
          _title,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontFamily: 'Montserrat',
            letterSpacing: double.minPositive,
            fontSize: 16,
          ),
        ),
        content: Theme(
          data: ThemeData(
            unselectedWidgetColor: Colors.black,
            splashColor: alphaAccent,
            highlightColor: alphaAccent,
          ),
          child: CupertinoScrollbar(
            child: SingleChildScrollView(
              child: RadioGroup<T>(
                groupValue: _selected.firstOrNull,
                onChanged: (option) {
                  if (option != null) _select({option});
                },
                child: Column(
                  children: [
                    for (final option in widget.options)
                      widget.singleChoice
                          ? RadioListTile<T>(
                              activeColor: accent,
                              title: _label(option),
                              value: option,
                            )
                          : CheckboxListTile(
                              activeColor: accent,
                              title: _label(option),
                              value: _selected.contains(option),
                              onChanged: (selected) => _select(
                                selected ?? false
                                    ? {..._selected, option}
                                    : _selected.difference({option}),
                              ),
                            ),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            //highlightColor: alphaAccent,
            //splashColor: alphaAccent,
            child: const Text(
              'CLOSE',
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontFamily: 'Montserrat',
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _label(T option) => Text(
    widget.labelOf(option),
    style: const TextStyle(color: Colors.black, fontFamily: 'Montserrat'),
  );
}
