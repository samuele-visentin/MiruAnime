import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/title_variants.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/pages/search_page/search_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/anime_row.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/cover_image.dart';

/// Says that the site doesn't have an anime of an online list, and shows the
/// [similar] ones.
class NotFoundView extends StatelessWidget {
  final ListedAnime anime;
  final List<Anime> similar;
  final VoidCallback onRetry;
  const NotFoundView({
    super.key,
    required this.anime,
    required this.similar,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isPhone = FormFactor.of(context).isPhone;
    final cover = _Cover(anime.thumbnail, width: isPhone ? 132 : 116);
    return PageLayout(
      title: '',
      showsBack: true,
      builder: (context) => ListView(
        padding: context.pagePadding.copyWith(left: 0, right: 0),
        children: [
          Padding(
            padding: context.sidePadding,
            child: isPhone
                ? Column(
                    spacing: 20,
                    children: [cover, _message(context, isCentered: true)],
                  )
                : Row(
                    spacing: 28,
                    children: [
                      cover,
                      Expanded(child: _message(context, isCentered: false)),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          AnimeRow(
            title: 'Forse cercavi',
            anime: similar,
            autofocus: FormFactor.of(context).isTv,
          ),
        ],
      ),
    );
  }

  Widget _message(BuildContext context, {required bool isCentered}) {
    final align = isCentered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: isCentered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          anime.title,
          textAlign: align,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: context.texts.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          similar.isEmpty
              ? 'Non l\'ho trovato su AnimeWorld. Può avere un altro nome, o non '
                    'esserci ancora.'
              : 'Non l\'ho trovato su AnimeWorld con questo nome. Guarda se è uno '
                    'di quelli qui sotto.',
          textAlign: align,
          style: context.texts.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: isCentered ? WrapAlignment.center : WrapAlignment.start,
          children: [
            AppButton(
              label: 'Cerca a mano',
              icon: Icons.search_rounded,
              style: AppButtonStyle.light,
              autofocus: similar.isEmpty && FormFactor.of(context).isTv,
              onTap: () => openPage(
                context,
                SearchPage(text: TitleVariants.short(anime.title)),
              ),
            ),
            AppButton(
              label: 'Riprova',
              icon: Icons.refresh_rounded,
              onTap: onRetry,
            ),
          ],
        ),
      ],
    );
  }
}

/// The poster of the anime, with the sign that it isn't there.
class _Cover extends StatelessWidget {
  static const _badge = 44.0;

  final String url;
  final double width;
  const _Cover(this.url, {required this.width});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: 0.55,
          child: CoverImage(
            url: url,
            width: width,
            height: width * 1.42,
            radius: 14,
          ),
        ),
        Positioned(
          right: -_badge / 4,
          bottom: -_badge / 4,
          child: Container(
            width: _badge,
            height: _badge,
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              shape: BoxShape.circle,
              border: Border.all(color: colors.outline),
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 22,
              color: colors.secondary,
            ),
          ),
        ),
      ],
    );
  }
}
