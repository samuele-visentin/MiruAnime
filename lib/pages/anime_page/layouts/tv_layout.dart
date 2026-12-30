import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/anime_header.dart';
import 'package:miru_anime/pages/anime_page/anime_tabs.dart';
import 'package:miru_anime/pages/anime_page/episode_list.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/backdrop.dart';

/// The main actions first, then all the episodes. The rest is in another page.
class TvAnimeLayout extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  const TvAnimeLayout({super.key, required this.details, required this.anime});

  void _openExtras(BuildContext context) => openPage(
    context,
    AppPage(
      title: anime.title,
      builder: (context) => CustomScrollView(
        slivers: [
          const SliverPadding(padding: EdgeInsets.only(top: 12)),
          SliverAnimeTabs(
            details: details,
            anime: anime,
            tabs: const [AnimeTab.details, AnimeTab.comments, AnimeTab.related],
          ),
          SliverPadding(
            padding: EdgeInsets.only(bottom: context.pagePadding.bottom),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return Stack(
      children: [
        TvBackdrop(details.cover),
        CustomScrollView(
          slivers: [
            SliverPadding(
              padding: padding.copyWith(bottom: 22),
              sliver: SliverToBoxAdapter(child: _header(context)),
            ),
            SliverPadding(
              padding: context.sidePadding.copyWith(bottom: 14),
              sliver: SliverToBoxAdapter(child: _episodesTitle(context)),
            ),
            SliverEpisodeNumbers(details),
            SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom)),
          ],
        ),
      ],
    );
  }

  Widget _header(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 24,
    children: [
      AnimePoster(
        url: details.cover,
        width: 132,
        onError: details.onCoverFailed,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              anime.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.texts.displayMedium,
            ),
            const SizedBox(height: 8),
            AnimeSummary(anime.info, textAlign: TextAlign.start),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ResumeButton(details),
                SaveButton(details),
                AppButton(
                  label: 'Dettagli',
                  icon: Icons.info_outline_rounded,
                  onTap: () => _openExtras(context),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );

  Widget _episodesTitle(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Episodi',
              style: context.texts.titleLarge!.copyWith(
                color: context.colors.secondary,
              ),
            ),
            Text(
              details.episodes.isEmpty
                  ? 'Non ci sono episodi'
                  : 'Tieni premuto OK per app esterna e commenti',
              style: context.texts.bodySmall!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
