import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/pressable.dart';

class AdvanceSearch extends StatefulWidget {
  const AdvanceSearch({super.key});

  @override
  State<AdvanceSearch> createState() => _AdvanceSearchState();
}

class _AdvanceSearchState extends State<AdvanceSearch> {
  /// Kept while the app is open, so that the last search can be refined.
  static final _filters = AnimeWorldFilters();

  void _search() => openPage(
    context,
    GenericPage(
      url: '${AnimeWorldEndPoints.advanceSearch}${_filters.query}&page=',
      name: 'Ricerca avanzata',
    ),
  );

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
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Ricerca avanzata',
      builder: (context) => Column(
        children: [
          Expanded(
            child: ListView(
              padding: context.pagePadding,
              children: [
                for (final (index, filter) in _filters.all.indexed)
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
                  onTap: () => setState(_filters.reset),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Cerca',
                    icon: Icons.search_rounded,
                    style: AppButtonStyle.primary,
                    onTap: _search,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
