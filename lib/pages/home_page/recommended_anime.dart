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

/// The recommended anime, one at a time and starting over after the last one,
/// under the name of the app.
class RecommendedAnime extends StatefulWidget {
  final List<Anime> anime;
  const RecommendedAnime({super.key, required this.anime});

  @override
  State<RecommendedAnime> createState() => _RecommendedAnimeState();
}

class _RecommendedAnimeState extends State<RecommendedAnime> {
  bool get _isSingle => widget.anime.length == 1;

  /// Far enough from the start to be able to go back from the first anime.
  late final _controller = PageController(
    initialPage: _isSingle ? 0 : widget.anime.length * 1000,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
    if (widget.anime.isEmpty) return header;
    return SizedBox(
      height: MediaQuery.paddingOf(context).top + 330,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: _isSingle ? 1 : null,
            itemBuilder: (_, page) =>
                _Slide(widget.anime[page % widget.anime.length]),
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
          'Miru',
          style: context.texts.titleLarge!.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textScaler: TextScaler.noScaling,
        ),
      ),
    ),
  );
}

class _Slide extends StatelessWidget {
  final Anime anime;
  const _Slide(this.anime);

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
                      Text('Raccomandati', style: texts.titleSmall),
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
