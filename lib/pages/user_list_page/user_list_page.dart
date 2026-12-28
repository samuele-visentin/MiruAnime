import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/saved_media_ids.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/logic/online_lists.dart';
import 'package:miru_anime/navigation/app_tab.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/user_list_page/find_anime_dialog.dart';
import 'package:miru_anime/pages/user_list_page/sort_filter.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';
import 'package:miru_anime/widgets/segmented_tabs.dart';
import 'package:miru_anime/widgets/source_badges.dart';
import 'package:provider/provider.dart';

/// The anime of the user: those saved on the device and, if there is an account,
/// those in the lists on AniList and MyAnimeList.
class UserListPage extends StatefulWidget {
  /// The one of the app if null.
  final AnimeLibrary? library;
  const UserListPage({super.key, this.library});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  late final _library = widget.library ?? AnimeLibrary();
  late final _anime = _library.watchAll();
  final _lists = OnlineLists.shared;
  late final CurrentTab _tab = context.read<CurrentTab>();
  var _sort = SortType.recent;
  bool _showsFinished = false;

  /// Null for all the lists.
  AnimeSource? _source;

  /// The IDs on the other sites of the anime on the device.
  Map<String, MediaIds> _ids = {};
  bool _isLinking = false;

  @override
  void initState() {
    super.initState();
    _tab.addListener(_onTabChanged);
    _onTabChanged();
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    super.dispose();
  }

  /// This page stays alive under the others: it is updated when it is shown.
  void _onTabChanged() {
    if (_tab.value == AppTab.list) _refresh();
  }

  Future<void> _refresh({bool isForced = false}) async {
    await _loadIds();
    await _lists.refresh(isForced: isForced);
    await _linkSaved();
  }

  Future<void> _loadIds() async {
    final ids = await SavedMediaIds.loadAll();
    if (mounted) setState(() => _ids = ids);
  }

  /// Finds the IDs of the anime saved before the app kept them, to
  /// recognize those that are also in the online lists.
  Future<void> _linkSaved() async {
    if (_isLinking || _lists.lists.values.every((list) => list.isEmpty)) return;
    _isLinking = true;
    try {
      final scraper = AnimeWorldScraper();
      for (final saved in await _library.watchAll().first) {
        if (!mounted) return;
        if (_ids.containsKey(saved.animeID)) continue;
        final found = (await scraper.searchCatalogue(saved.title))
            .where((anime) => anime.animeID == saved.animeID);
        final ids = found.firstOrNull?.ids ?? const MediaIds();
        await SavedMediaIds.save(saved.animeID, ids);
        if (mounted) setState(() => _ids = {..._ids, saved.animeID: ids});
      }
    } catch (_) {
      // Tried again the next time.
    } finally {
      _isLinking = false;
    }
  }

  Future<void> _open(ListedAnime anime) async {
    if (!anime.isOnlyOnline) return openAnime(context, anime);
    final found = await FindAnimeDialog.show(context, anime);
    if (found == null || !mounted) return;
    await openPage(context, AnimePage(url: found.link));
  }

  void _chooseSort() => showAppDialog<void>(
    context: context,
    isSheet: true,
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
      header: ListenableBuilder(
        listenable: _lists,
        builder: (context, _) => _header(context, isPhone ? tabs : null),
      ),
      builder: (context) =>
          ListenableBuilder(listenable: _lists, builder: (_, _) => _grid()),
    );
  }

  /// The choice of the list, if the user has more than the one on the device.
  Widget _header(BuildContext context, Widget? tabs) {
    final online = _lists.lists.keys;
    final errors = _lists.errors;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          ?tabs,
          if (online.isNotEmpty)
            SegmentedTabs(
              options: [null, AnimeSource.local, ...online],
              labelOf: (source) => source?.label ?? 'Tutti',
              selected: online.contains(_source) || _source == AnimeSource.local
                  ? _source
                  : null,
              onSelected: (source) => setState(() => _source = source),
              expanded: tabs != null,
            ),
          for (final error in errors)
            Text(
              error,
              style: context.texts.bodySmall!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Widget _grid() => StreamBuilder(
    stream: _anime,
    builder: (_, snapshot) {
      final saved = snapshot.data;
      if (saved == null) return const SizedBox.shrink();
      final online = _lists.lists;
      final source = online.containsKey(_source) || _source == AnimeSource.local
          ? _source
          : null;
      final anime = mergeLists(saved, online, _ids).where(
        (anime) =>
            anime.isFinished == _showsFinished &&
            (source == null || anime.sources.contains(source)),
      );
      final grid = AnimeGrid<ListedAnime>(
        key: PageStorageKey('list$_showsFinished$source'),
        anime: _sort.sort(anime),
        episodeOf: (anime) => anime.label,
        badgeOf: online.isEmpty ? null : (anime) => SourceBadges(anime.sources),
        onTap: _open,
        emptyText: _lists.isRefreshing && online.isNotEmpty
            ? 'Carico le tue liste…'
            : _showsFinished
            ? 'Qui trovi gli anime che hai finito.'
            : 'Apri un anime e aggiungilo alla lista per ritrovarlo qui.',
      );
      return online.isEmpty
          ? grid
          : AppRefreshIndicator(
              onRefresh: () => _refresh(isForced: true),
              child: grid,
            );
    },
  );
}
