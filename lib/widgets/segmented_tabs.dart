import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// A choice among a few options, always all visible.
class SegmentedTabs<T> extends StatelessWidget {
  static const _radius = 16.0;
  static const _padding = 4.0;

  final List<T> options;
  final String Function(T option) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Whether the options fill the available width.
  final bool expanded;

  const SegmentedTabs({
    super.key,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final option in options)
            expanded
                ? Expanded(child: _tab(context, option))
                : _tab(context, option),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, T option) {
    final colors = context.colors;
    final isSelected = option == selected;
    return Pressable.outlined(
      onTap: () => onSelected(option),
      isSelected: isSelected,
      radius: _radius - _padding,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: EdgeInsets.symmetric(horizontal: expanded ? 4 : 18),
        alignment: expanded ? Alignment.center : null,
        decoration: BoxDecoration(
          color: isSelected ? colors.inverseSurface : null,
          borderRadius: BorderRadius.circular(_radius - _padding),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            labelOf(option),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.titleSmall!.copyWith(
              color: isSelected
                  ? colors.onInverseSurface
                  : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
