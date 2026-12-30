import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/sites/animeworld/list_filters.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/filter_list.dart';

/// Changes the filters of a list, that is updated when the page is closed.
class FilterPage extends StatelessWidget {
  final ListFilters filters;
  const FilterPage(this.filters, {super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Filtri',
    builder: (context) => FilterList(
      filters: filters.all,
      onReset: filters.reset,
      confirmLabel: 'Mostra',
      confirmIcon: Icons.check_rounded,
      onConfirm: () => Navigator.of(context).pop(),
    ),
  );
}

/// Opens the [FilterPage] of a list, and tells how many filters are active.
class FiltersButton extends StatelessWidget {
  final ListFilters filters;

  /// Called when the user comes back with different filters.
  final VoidCallback onChanged;
  const FiltersButton(this.filters, {super.key, required this.onChanged});

  Future<void> _open(BuildContext context) async {
    final before = filters.query;
    await openPage(context, FilterPage(filters));
    if (context.mounted && filters.query != before) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final count = filters.activeCount;
    final icon = count == 0
        ? Icons.filter_alt_outlined
        : Icons.filter_alt_rounded;
    final label = count == 0 ? 'Filtri' : 'Filtri · $count';
    return FormFactor.of(context).isPhone
        ? AppIconButton(
            icon: icon,
            label: label,
            color: count == 0 ? null : Theme.of(context).colorScheme.secondary,
            onTap: () => _open(context),
          )
        : AppButton(icon: icon, label: label, onTap: () => _open(context));
  }
}
