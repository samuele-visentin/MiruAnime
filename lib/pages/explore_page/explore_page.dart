import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/sites/animeworld/anime_section.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_search.dart';
import 'package:miru_anime/pages/advance_search/advance_search.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/pages/explore_page/genre.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/pages/news_page/news_page.dart';
import 'package:miru_anime/pages/upcoming_page/upcoming_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_grid.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/search_field.dart';
import 'package:miru_anime/widgets/section_title.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// Searches an anime by title, or shows the other ways to find one.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _text = TextEditingController();
  final _search = AnimeSearch(
    (title) => AnimeWorldScraper().getSearchList(title),
  );

  @override
  void dispose() {
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageLayout(
      title: 'Esplora',
      builder: (context) => Column(
        children: [
          Padding(
            padding: context.sidePadding.copyWith(top: 8, bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _text,
                    onChanged: _search.onChanged,
                    onSubmitted: _search.submit,
                  ),
                ),
                const SizedBox(width: 10),
                _advancedSearchButton(),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([_text, _search]),
              builder: (_, _) => _content(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _advancedSearchButton() {
    void open() => openPage(context, const AdvanceSearch());
    return FormFactor.of(context).isPhone
        ? AppIconButton(
            icon: Icons.filter_alt_outlined,
            label: 'Ricerca avanzata',
            onTap: open,
          )
        : AppButton(
            icon: Icons.filter_alt_outlined,
            label: 'Ricerca avanzata',
            onTap: open,
          );
  }

  Widget _content() {
    if (_text.text.trim().isEmpty) return const _Shortcuts();
    if (_search.isLoading) return const AnimeGridSkeleton();
    if (_search.error case final error?) {
      return DefaultErrorPage(
        error: '$error',
        onRetry: () => _search.submit(_text.text),
      );
    }
    final results = _search.results;
    return results == null
        ? const SizedBox.shrink()
        : AnimeGrid(
            anime: results,
            emptyText:
                'Nessun anime con questo titolo. Prova una parola sola o usa '
                'la ricerca avanzata.',
          );
  }
}

class _Shortcuts extends StatelessWidget {
  static const _categories = [
    AnimeSection.anime,
    AnimeSection.movie,
    AnimeSection.ova,
    AnimeSection.ona,
    AnimeSection.special,
    AnimeSection.music,
  ];

  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return ListView(
      key: const PageStorageKey('shortcuts'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(bottom: padding.bottom),
      children: [
        Padding(
          padding: context.sidePadding.copyWith(top: 8),
          child: _tiles(context),
        ),
        const SectionTitle('Categorie'),
        _wrap(context, [
          for (final section in _categories)
            AppButton(
              label: section.name,
              onTap: () => _openSection(context, section),
            ),
        ]),
        const SectionTitle('Generi'),
        Padding(
          padding: context.sidePadding.copyWith(top: 6),
          child: _columns([
            for (final genre in Genre.values)
              AppButton(
                label: genre.name,
                leading: SvgPicture.asset(
                  genre.iconAsset,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    context.colors.secondary,
                    BlendMode.srcIn,
                  ),
                ),
                alignStart: true,
                onTap: () => openPage(
                  context,
                  GenericPage(url: genre.url, name: genre.name),
                ),
              ),
          ], tabletColumns: 4),
        ),
      ],
    );
  }

  static void _openSection(BuildContext context, AnimeSection section) =>
      openPage(context, GenericPage(url: section.url, name: section.name));

  Widget _wrap(BuildContext context, List<Widget> children) => Padding(
    padding: context.sidePadding.copyWith(top: 6),
    child: Wrap(spacing: 10, runSpacing: 10, children: children),
  );

  /// Buttons of the same size, in two columns on phones.
  static Widget _columns(List<Widget> buttons, {int tabletColumns = 3}) =>
      LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 10.0;
          final columns = FormFactor.of(context).isPhone ? 2 : tabletColumns;
          final width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final button in buttons)
                SizedBox(width: width.floorToDouble(), child: button),
            ],
          );
        },
      );

  Widget _tiles(BuildContext context) {
    Widget tile(String label, IconData icon, VoidCallback onTap) =>
        AppButton(label: label, icon: icon, alignStart: true, onTap: onTap);
    return _columns([
      tile(
        'Ultimi episodi',
        Icons.tv_rounded,
        () => _openSection(context, AnimeSection.last),
      ),
      tile(
        'Nuove aggiunte',
        Icons.add_rounded,
        () => _openSection(context, AnimeSection.newAdded),
      ),
      tile(
        'In corso',
        Icons.schedule_rounded,
        () => _openSection(context, AnimeSection.ongoing),
      ),
      tile(
        'Prossime uscite',
        Icons.calendar_month_rounded,
        () => openPage(context, const UpcomingPage()),
      ),
      tile(
        'News',
        Icons.newspaper_rounded,
        () => openPage(context, const NewsPage()),
      ),
      tile(
        'Casuale',
        Icons.shuffle_rounded,
        () => openPage(context, const AnimePage.random()),
      ),
    ]);
  }
}
