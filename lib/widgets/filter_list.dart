import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/pressable.dart';

/// Filters that can be changed, above a button to clear them and the main one of
/// the page.
class FilterList extends StatefulWidget {
  final List<SearchFilter> filters;
  final VoidCallback onReset;
  final String confirmLabel;
  final IconData confirmIcon;
  final VoidCallback onConfirm;

  const FilterList({
    super.key,
    required this.filters,
    required this.onReset,
    required this.confirmLabel,
    required this.confirmIcon,
    required this.onConfirm,
  });

  @override
  State<FilterList> createState() => _FilterListState();
}

class _FilterListState extends State<FilterList> {
  void _choose(SearchFilter filter) => showAppDialog<void>(
    context: context,
    isSheet: true,
    builder: (_) => DropdownAlert(
      label: filter.label,
      options: filter.options,
      labelOf: (option) => option.label,
      selected: filter.selected.toSet(),
      singleChoice: filter.singleChoice,
      onChanged: (selected) => setState(() => filter.select(selected)),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView(
          padding: context.pagePadding,
          children: [
            for (final (index, filter) in widget.filters.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FilterButton(
                  filter,
                  autofocus: index == 0 && FormFactor.of(context).isTv,
                  onTap: () => _choose(filter),
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: context.pagePadding.copyWith(top: 10),
        child: Row(
          spacing: 12,
          children: [
            AppButton(
              label: 'Azzera',
              icon: Icons.restart_alt_rounded,
              onTap: () => setState(widget.onReset),
            ),
            Expanded(
              child: AppButton(
                label: widget.confirmLabel,
                icon: widget.confirmIcon,
                style: AppButtonStyle.primary,
                onTap: widget.onConfirm,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// The name of a filter, and what is selected.
class _FilterButton extends StatelessWidget {
  static const _radius = 14.0;

  final SearchFilter filter;
  final VoidCallback onTap;
  final bool autofocus;
  const _FilterButton(
    this.filter, {
    required this.onTap,
    required this.autofocus,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final selected = filter.selected.map((option) => option.label);
    return Pressable.outlined(
      onTap: onTap,
      autofocus: autofocus,
      radius: _radius,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          spacing: 12,
          children: [
            Text(filter.label, style: texts.titleMedium),
            Expanded(
              child: Text(
                selected.isEmpty ? 'Tutti' : selected.join(', '),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: texts.bodyMedium!.copyWith(
                  color: selected.isEmpty
                      ? colors.onSurfaceVariant
                      : colors.secondary,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
