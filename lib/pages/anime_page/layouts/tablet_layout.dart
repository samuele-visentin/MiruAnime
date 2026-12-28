import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/anime_header.dart';
import 'package:miru_anime/pages/anime_page/anime_tabs.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';

/// The poster and the buttons stay still while the rest scrolls at their side.
class TabletAnimeLayout extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  const TabletAnimeLayout({
    super.key,
    required this.details,
    required this.anime,
  });

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: isWide ? 340 : 270,
              child: SingleChildScrollView(
                padding: padding.copyWith(right: 0),
                child: _summary(context),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(padding: EdgeInsets.only(top: padding.top)),
                  SliverAnimeTabs(
                    details: details,
                    anime: anime,
                    episodeColumns: isWide ? 2 : 1,
                  ),
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: padding.bottom),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summary(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [const PageBackButton(), ShareButton(details)],
      ),
      const SizedBox(height: 18),
      AnimePoster(url: anime.image, width: 210),
      const SizedBox(height: 18),
      Text(anime.title, style: context.texts.headlineSmall),
      const SizedBox(height: 8),
      AnimeSummary(anime.info),
      const SizedBox(height: 18),
      Row(
        spacing: 12,
        children: [
          Expanded(child: ResumeButton(details)),
          SaveButton(details, isCompact: true),
        ],
      ),
    ],
  );
}
