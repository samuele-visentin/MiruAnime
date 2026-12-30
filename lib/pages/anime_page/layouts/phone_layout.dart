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
import 'package:miru_anime/widgets/fixed_image_view.dart';
import 'package:miru_anime/widgets/scroll_edge.dart';

/// Everything in one column, that scrolls over the image of the anime.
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
    final imageHeight = MediaQuery.paddingOf(context).top + _imageHeight;
    return Stack(
      children: [
        FixedImageView(
          image: _image(context),
          imageHeight: imageHeight,
          child: CustomScrollView(
            controller: _controller,
            slivers: [
              SliverToBoxAdapter(child: _header(context, imageHeight)),
              SliverAnimeTabs(details: details, anime: anime),
              SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom)),
            ],
          ),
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

  Widget _image(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CoverImage(
        url: details.cover,
        width: double.infinity,
        height: double.infinity,
        radius: 0,
      ),
      // The buttons and the status bar go over the image.
      ColoredBox(color: context.colors.surface.withValues(alpha: 0.15)),
    ],
  );

  Widget _header(BuildContext context, double imageHeight) {
    return Padding(
      padding: context.sidePadding.copyWith(top: imageHeight - _overlap),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 16,
            children: [
              AnimePoster(
                url: details.cover,
                width: 112,
                onError: details.onCoverFailed,
              ),
              Expanded(
                child: Column(
                  spacing: 8,
                  children: [AnimeTitle(anime.title), AnimeSummary(anime.info)],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: PlayActions(details),
          ),
        ],
      ),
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
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final showsTitle =
            controller.hasClients && controller.offset > titleEnd;
        final style = showsTitle
            ? AppIconButtonStyle.surface
            : AppIconButtonStyle.glass;
        final color = ScrollEdge.barColor(context, isScrolled: showsTitle);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: ScrollEdge.duration,
              padding: context.pagePadding.copyWith(bottom: 10),
              color: color.withValues(alpha: showsTitle ? 1 : 0),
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
            ),
            ScrollEdge(isVisible: showsTitle, color: color),
          ],
        );
      },
    );
  }
}
