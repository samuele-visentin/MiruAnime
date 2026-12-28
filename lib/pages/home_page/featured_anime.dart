import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';

/// The first anime of a ranking, under the button for a random one. It goes over
/// its [FeaturedImage].
class FeaturedAnime extends StatelessWidget {
  /// If it is null, there is only the button.
  final Anime? anime;

  /// Why the anime is here.
  final String label;
  const FeaturedAnime(this.anime, {super.key, required this.label});

  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 330;

  /// How much the page can scroll before the title goes under the status bar.
  static const titleOffset = 190.0;

  @override
  Widget build(BuildContext context) {
    final button = Padding(
      padding: context.pagePadding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AppIconButton(
            icon: Icons.shuffle_rounded,
            label: 'Anime casuale',
            style: AppIconButtonStyle.glass,
            onTap: () => openPage(context, const AnimePage.random()),
          ),
        ],
      ),
    );
    final anime = this.anime;
    if (anime == null) return button;
    return GestureDetector(
      // Also where there is only the image, that is behind the page.
      behavior: HitTestBehavior.opaque,
      onTap: () => openAnime(context, anime),
      child: SizedBox(
        height: heightOf(context),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: _duration,
                child: _Title(anime, label: label, key: ValueKey(label)),
              ),
            ),
            button,
          ],
        ),
      ),
    );
  }
}

const _duration = Duration(milliseconds: 300);

/// The image of [FeaturedAnime], that stays still behind the page.
class FeaturedImage extends StatelessWidget {
  final Anime anime;
  const FeaturedImage(this.anime, {super.key});

  @override
  Widget build(BuildContext context) {
    final background = context.colors.surface;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: _duration,
          child: CoverImage(
            key: ValueKey(anime.thumbnail),
            url: anime.thumbnail,
            width: double.infinity,
            height: double.infinity,
            radius: 0,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                // The status bar has to be readable also over a light image.
                background.withValues(alpha: 0.6),
                background.withValues(alpha: 0),
              ],
              stops: const [0, 0.25],
            ),
          ),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  final Anime anime;
  final String label;
  const _Title(this.anime, {super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Padding(
      padding: context.sidePadding.copyWith(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: texts.titleSmall),
                const SizedBox(height: 4),
                Text(
                  anime.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: FormFactor.of(context).isPhone
                      ? texts.displaySmall
                      : texts.displayLarge,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          AppButton(
            label: 'Apri',
            style: AppButtonStyle.primary,
            onTap: () => openAnime(context, anime),
          ),
        ],
      ),
    );
  }
}
