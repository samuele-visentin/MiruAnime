import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/anime_header.dart';
import 'package:miru_anime/pages/anime_page/anime_tabs.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/cover_image.dart';

/// Everything in one column, under the image of the anime.
class PhoneAnimeLayout extends StatefulWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  const PhoneAnimeLayout({
    super.key,
    required this.details,
    required this.anime,
  });

  @override
  State<PhoneAnimeLayout> createState() => _PhoneAnimeLayoutState();
}

class _PhoneAnimeLayoutState extends State<PhoneAnimeLayout> {
  static const _imageHeight = 210.0;

  /// How much the poster goes over the image.
  static const _overlap = 112.0;

  /// After this distance the title is no longer on the page.
  static const _titleEnd = 200.0;

  final _controller = ScrollController();

  AnimeDetails get details => widget.details;
  AnimeWorldSpecificAnime get anime => widget.anime;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return Stack(
      children: [
        CustomScrollView(
          controller: _controller,
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverAnimeTabs(details: details, anime: anime),
            SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom)),
          ],
        ),
        _TopBar(
          details: details,
          title: anime.title,
          controller: _controller,
          titleEnd: _titleEnd,
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final background = context.colors.surface;
    final imageHeight = MediaQuery.paddingOf(context).top + _imageHeight;
    return Stack(
      children: [
        SizedBox(
          height: imageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CoverImage(
                url: anime.image,
                width: double.infinity,
                height: imageHeight,
                radius: 0,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [background.withValues(alpha: 0.15), background],
                    stops: const [0.2, 0.98],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: context.sidePadding.copyWith(top: imageHeight - _overlap),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 16,
                children: [
                  AnimePoster(url: anime.image, width: 112),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(anime.title, style: context.texts.headlineSmall),
                        AnimeSummary(anime.info),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(child: ResumeButton(details)),
                    SaveButton(details, isCompact: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The buttons that stay there while the page scrolls, with the title once it
/// is no longer on the page.
class _TopBar extends StatelessWidget {
  final AnimeDetails details;
  final String title;
  final ScrollController controller;
  final double titleEnd;
  const _TopBar({
    required this.details,
    required this.title,
    required this.controller,
    required this.titleEnd,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final showsTitle =
            controller.hasClients && controller.offset > titleEnd;
        final style = showsTitle
            ? AppIconButtonStyle.surface
            : AppIconButtonStyle.glass;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: context.pagePadding.copyWith(bottom: 10),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: showsTitle ? 1 : 0),
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(
                  alpha: showsTitle ? 1 : 0,
                ),
              ),
            ),
          ),
          child: Row(
            children: [
              PageBackButton(style: style),
              Expanded(
                child: showsTitle
                    ? Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium,
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 14),
              ShareButton(details, style: style),
            ],
          ),
        );
      },
    );
  }
}
