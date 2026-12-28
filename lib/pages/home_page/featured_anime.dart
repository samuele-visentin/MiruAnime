import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/anime_page/anime_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_card.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/glass.dart';

/// The first anime of a ranking, under the name of the app.
class FeaturedAnime extends StatelessWidget {
  /// If it is null, there are only the name and the buttons.
  final Anime? anime;

  /// Why the anime is here.
  final String label;
  const FeaturedAnime(this.anime, {super.key, required this.label});

  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 330;

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: context.pagePadding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Logo(),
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
    if (anime == null) return header;
    return SizedBox(
      height: heightOf(context),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _Cover(anime, label: label, key: ValueKey(label)),
            ),
          ),
          header,
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Glass(
    borderRadius: BorderRadius.circular(22),
    child: Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Center(
        widthFactor: 1,
        child: Text(
          'MiruAnime',
          style: context.texts.titleLarge!.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textScaler: TextScaler.noScaling,
        ),
      ),
    ),
  );
}

class _Cover extends StatelessWidget {
  final Anime anime;
  final String label;
  const _Cover(this.anime, {super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final background = context.colors.surface;
    final texts = context.texts;
    return GestureDetector(
      onTap: () => openAnime(context, anime),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CoverImage(
            url: anime.thumbnail,
            width: double.infinity,
            height: double.infinity,
            radius: 0,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  background.withValues(alpha: 0),
                  background.withValues(alpha: 0.75),
                  background,
                ],
                stops: const [0.3, 0.7, 0.96],
              ),
            ),
          ),
          Padding(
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
          ),
        ],
      ),
    );
  }
}
