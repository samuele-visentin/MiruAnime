import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/user_list_page/sort_filter.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';

/// The anime saved by the user.
class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  final _anime = AnimeLibrary().watchAll();
  var _sort = SortType.recent;
  bool _showsFinished = false;

  void _chooseSort() => showDialog<void>(
    context: context,
    builder: (_) => DropdownAlert(
      label: 'Ordine',
      options: SortType.values,
      labelOf: (sort) => sort.label,
      selected: {_sort},
      singleChoice: true,
      onChanged: (selected) => setState(() => _sort = selected.single),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isPhone = FormFactor.of(context).isPhone;
    final tabs = SegmentedTabs(
      options: const [false, true],
      labelOf: (isFinished) => isFinished ? 'Finiti' : 'In corso',
      selected: _showsFinished,
      onSelected: (isFinished) => setState(() => _showsFinished = isFinished),
      expanded: isPhone,
    );
    final sortButton = isPhone
        ? AppIconButton(
            icon: Icons.swap_vert_rounded,
            label: 'Ordine: ${_sort.label}',
            onTap: _chooseSort,
          )
        : AppButton(
            icon: Icons.swap_vert_rounded,
            label: _sort.label,
            onTap: _chooseSort,
          );
    return PageLayout(
      title: 'La mia lista',
      trailing: Row(spacing: 14, children: [if (!isPhone) tabs, sortButton]),
      builder: (context) => Column(
        children: [
          if (isPhone)
            Padding(
              padding: context.sidePadding.copyWith(top: 10, bottom: 4),
              child: tabs,
            ),
          Expanded(child: _grid()),
        ],
      ),
    );
  }

  Widget _grid() => StreamBuilder(
    stream: _anime,
    builder: (_, snapshot) {
      final saved = snapshot.data;
      if (saved == null) return const SizedBox.shrink();
      return AnimeGrid(
        key: PageStorageKey('list$_showsFinished'),
        anime: _sort
            .sort(saved.where((e) => e.userFinishedToWatch == _showsFinished))
            .map(Anime.fromDatabase)
            .toList(),
        episodeOf: (anime) => episodeLabel(anime.info),
        emptyText: _showsFinished
            ? 'Qui trovi gli anime che hai finito.'
            : 'Apri un anime e aggiungilo alla lista per ritrovarlo qui.',
      );
    },
  );
}
