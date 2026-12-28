import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/utils/platform.dart';
import 'package:miru_anime/widgets/sliding_tabs.dart';

/// A choice among a few options, always all visible. It can be changed also by
/// sliding a finger.
class SegmentedTabs<T> extends StatelessWidget {
  static const _radius = 16.0;
  static const _padding = 4.0;

  /// More than half of the height, also with a bigger text.
  static const _roundRadius = 60.0;

  final List<T> options;
  final String Function(T option) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Whether the options fill the available width.
  final bool expanded;

  /// Whether the current option takes the focus of a remote control.
  final bool autofocus;

  const SegmentedTabs({
    super.key,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    this.expanded = true,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // On iOS the sides are round, like in its bars.
    final radius = context.isIOS ? null : _radius;
    final selected = options.indexOf(this.selected);
    final tabs = Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(radius ?? _roundRadius),
        border: Border.all(color: colors.outline),
      ),
      child: SlidingTabs(
        count: options.length,
        selected: selected < 0 ? null : selected,
        onSelected: (index) => onSelected(options[index]),
        labelOf: (index) => labelOf(options[index]),
        itemBuilder: (index, {required isSelected}) =>
            _label(context, labelOf(options[index]), isSelected: isSelected),
        radius: radius == null ? null : radius - _padding,
        autofocus: autofocus,
      ),
    );
    // All the tabs are as wide as the widest one.
    return expanded ? tabs : IntrinsicWidth(child: tabs);
  }

  Widget _label(
    BuildContext context,
    String label, {
    required bool isSelected,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 44),
    padding: EdgeInsets.symmetric(horizontal: expanded ? 4 : 18),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.texts.titleSmall!.copyWith(
          color: isSelected
              ? context.colors.onInverseSurface
              : context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}
