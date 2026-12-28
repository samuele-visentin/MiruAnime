import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/home_page/home_content.dart';
import 'package:miru_anime/pages/home_page/recommended_anime.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/widgets/anime_row.dart';
import 'package:miru_anime/widgets/backdrop.dart';

/// The home page on television: the focused anime is shown at the top, and its
/// row always moves to the same place.
class TvHomeContent extends StatefulWidget {
  final AnimeWorldHomePage page;

  /// The anime that the user is watching.
  final List<Anime> ongoing;
  const TvHomeContent({super.key, required this.page, required this.ongoing});

  static const headerHeight = 196.0;

  @override
  State<TvHomeContent> createState() => _TvHomeContentState();
}

typedef _Row = ({
  String title,
  List<Anime> anime,
  String? Function(Anime)? episodeOf,
  bool isRanked,
});

class _TvHomeContentState extends State<TvHomeContent> {
  /// The anime with the focus, and the line above its title.
  (Anime, String)? _focused;

  List<_Row> get _rows => [
    (
      title: 'Continua a guardare',
      anime: widget.ongoing,
      episodeOf: (anime) => episodeLabel(anime.info),
      isRanked: false,
    ),
    if (widget.page.topAnime.firstOrNull case final today?)
      _row('Top anime di oggi', today, isRanked: true),
    if (widget.page.topAnime.elementAtOrNull(1) case final week?)
      _row('Top anime della settimana', week, isRanked: true),
    if (widget.page.topAnime.elementAtOrNull(2) case final month?)
      _row('Top anime del mese', month, isRanked: true),
    _row(RecommendedAnime.title, widget.page.recommended),
    for (final (title, anime) in homeSections(widget.page)) _row(title, anime),
  ].where((row) => row.anime.isNotEmpty).toList();

  static _Row _row(String title, List<Anime> anime, {bool isRanked = false}) =>
      (title: title, anime: anime, episodeOf: null, isRanked: isRanked);

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final padding = context.pagePadding;
    final focused =
        _focused ??
        (rows.isEmpty ? null : (rows.first.anime.first, rows.first.title));
    return Stack(
      children: [
        if (focused case (final anime, final label)) ...[
          TvBackdrop(anime.thumbnail),
          Padding(
            padding: padding.copyWith(top: padding.top + 16),
            child: SizedBox(width: 500, child: _header(anime, label)),
          ),
        ],
        Positioned.fill(
          top: TvHomeContent.headerHeight,
          child: ListView.builder(
            // The rows above and below have to be ready to take the focus.
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            // The last row can reach the top too.
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: rows.length,
            // A row that comes or goes above doesn't take the focus from the others.
            findChildIndexCallback: (key) {
              final index = rows.indexWhere(
                (row) => ValueKey(row.title) == key,
              );
              return index < 0 ? null : index;
            },
            itemBuilder: (_, index) => _SnappingRow(
              key: ValueKey(rows[index].title),
              child: _content(rows[index], isFirst: index == 0),
            ),
          ),
        ),
      ],
    );
  }

  Widget _content(_Row row, {required bool isFirst}) {
    void onFocus(Anime anime) => setState(
      () => _focused = (anime, row.episodeOf?.call(anime) ?? row.title),
    );
    if (row.title == RecommendedAnime.title) {
      return RecommendedAnime(row.anime, autofocus: isFirst, onFocus: onFocus);
    }
    return AnimeRow(
      title: row.title,
      anime: row.anime,
      episodeOf: row.episodeOf,
      isRanked: row.isRanked,
      autofocus: isFirst,
      onFocus: onFocus,
    );
  }

  Widget _header(Anime anime, String label) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: texts.titleMedium!.copyWith(color: context.colors.secondary),
        ),
        const SizedBox(height: 6),
        Text(
          anime.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: texts.displayMedium,
        ),
      ],
    );
  }
}

/// Scrolls the page to put this row at the top when it gets the focus.
class _SnappingRow extends StatelessWidget {
  final Widget child;
  const _SnappingRow({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (hasFocus) {
      if (!hasFocus) return;
      // After the focused anime has asked to be shown, to have the last word.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => scheduleMicrotask(() {
          if (!context.mounted) return;
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }),
      );
    },
    child: child,
  );
}
