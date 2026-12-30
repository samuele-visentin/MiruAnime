import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/filter_list.dart';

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

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Ricerca avanzata',
    builder: (_) => FilterList(
      filters: _filters.all,
      onReset: _filters.reset,
      confirmLabel: 'Cerca',
      confirmIcon: Icons.search_rounded,
      onConfirm: _search,
    ),
  );
}
