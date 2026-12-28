import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/search_filter.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/utils/transition.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/rounded_label.dart';
import 'package:miru_anime/widgets/underline_title_close_button.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

class AdvanceSearch extends StatefulWidget {
  static const route = '/advanceSearch';
  const AdvanceSearch({super.key});

  @override
  State<AdvanceSearch> createState() => _AdvanceSearchState();
}

class _AdvanceSearchState extends State<AdvanceSearch> {

  /// Kept while the app is open, so that the last search can be refined.
  static final _filters = AnimeWorldFilters();

  void _resetFilters() => setState(_filters.reset);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      route: AdvanceSearch.route,
      child: Column(
        children: [
          const UnderlineTitleWithCloseButton(text: 'Ricerca avanzata'),
          Expanded(
            child: CupertinoScrollbar(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                children: [
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10,),),
                  for (final filter in _filters.all) _filterButton(filter),
                  _resetButton(),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 5)),
                  _searchBar(),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 5)),
                ],
              ),
            ),
          ),
        ],
      )
    );
  }

  Widget _searchBar() {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_,_,_) => GenericPage(
              url: '${AnimeWorldEndPoints.advanceSearch}${_filters.query}&page=',
              name: 'Ricerca avanzata',
              route: ''
            ),
            transitionsBuilder: transitionBuilder
          )
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Container(
          height: 50,
          //margin: const EdgeInsets.only(bottom: 30),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(left: 20),
                child: FaIcon(FontAwesomeIcons.magnifyingGlassPlus,
                    size: 16, color: Colors.black),
              ),
              Expanded(
                child: Container(
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 35),
                  child: const Text(
                    'Ricerca avanzata',
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(color: Colors.black, fontSize: 18, fontFamily: 'Montserrat'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _filterButton(SearchFilter filter) {
    return GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (_) => DropdownAlert(
          label: filter.label,
          options: filter.options,
          labelOf: (option) => option.label,
          selected: filter.selected.toSet(),
          singleChoice: filter.singleChoice,
          onChanged: filter.select,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: RoundedLabel(name: filter.label),
      ),
    );
  }

  Widget _resetButton() {
    return GestureDetector(
      onTap: () {
        _resetFilters();
        // TODO: Implementare una logica di undo
        Fluttertoast.showToast(
          msg: 'Filtri cancellati',
          toastLength: Toast.LENGTH_LONG
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Container(
          height: 50,
          //margin: const EdgeInsets.only(bottom: 30),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(left: 20),
                child: FaIcon(FontAwesomeIcons.replyAll,
                    size: 16, color: Colors.black),
              ),
              Expanded(
                child: Container(
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 35),
                  child: const Text(
                    'Resetta filtri',
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(color: Colors.black, fontSize: 18, fontFamily: 'Montserrat'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
