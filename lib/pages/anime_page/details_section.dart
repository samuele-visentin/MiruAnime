import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/anime_cast.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/comments.dart';
import 'package:miru_anime/pages/generic_section/generic_page.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/section_title.dart';
import 'package:miru_anime/widgets/skeleton.dart';

/// The plot, the information and the characters of an anime.
class DetailsSection extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  const DetailsSection({super.key, required this.details, required this.anime});

  @override
  Widget build(BuildContext context) {
    final info = anime.info;
    // They open the list of the anime that have them in common.
    final links = [info.season, info.audio, info.status, ...info.studio];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Trama'),
        Padding(
          padding: context.sidePadding,
          child: Text(
            anime.description,
            style: context.texts.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
        const SectionTitle('Informazioni'),
        Padding(
          padding: context.sidePadding.copyWith(top: 4),
          child: _InfoGrid({
            if (anime.nextEpisode.isNotEmpty)
              'Prossimo episodio': anime.nextEpisode,
            'Categoria': info.categoria,
            'Uscita': info.releaseDate,
            'Episodi': info.numberEpisode,
            'Durata': info.durata,
            'Voto': info.voto,
            'Visualizzazioni': info.views,
          }),
        ),
        const SectionTitle('Generi'),
        _links(context, info.genre),
        const SectionTitle('Altri anime con'),
        _links(context, links),
        const SectionTitle('Cast'),
        _CastRow(load: details.cast),
      ],
    );
  }

  Widget _links(BuildContext context, List<Href> links) => Padding(
    padding: context.sidePadding.copyWith(top: 4),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final link in links)
          if (link.name.isNotEmpty)
            AppButton(
              label: link.name,
              onTap: () => openPage(
                context,
                GenericPage(
                  url: AnimeWorldEndPoints.paged(link.url),
                  name: link.name,
                ),
              ),
            ),
      ],
    ),
  );
}

/// Names and values in columns.
class _InfoGrid extends StatelessWidget {
  final Map<String, String> info;
  const _InfoGrid(this.info);

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return LayoutBuilder(
      builder: (_, constraints) {
        final columns = constraints.maxWidth < 500 ? 2 : 3;
        return Wrap(
          runSpacing: 16,
          children: [
            for (final MapEntry(key: name, :value) in info.entries)
              SizedBox(
                width: (constraints.maxWidth / columns).floorToDouble(),
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: texts.labelMedium!.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      Text(value, style: texts.titleMedium),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CastRow extends StatefulWidget {
  final Future<List<AnimeCast>> Function() load;
  const _CastRow({required this.load});

  @override
  State<_CastRow> createState() => _CastRowState();
}

class _CastRowState extends State<_CastRow> {
  static const _width = 100.0;
  static const _height = 136.0;

  late Future<List<AnimeCast>> _cast = widget.load();

  void _retry() => setState(() {
    _cast = widget.load();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _cast,
      builder: (_, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Skeleton(
            child: Padding(
              padding: context.sidePadding.copyWith(top: 8),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: SkeletonBox(width: _width, height: _height),
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: context.sidePadding,
            child: InlineError(
              message: 'Non è stato possibile caricare i personaggi.',
              onRetry: _retry,
            ),
          );
        }
        final cast = snapshot.data!;
        if (cast.isEmpty) {
          return Padding(
            padding: context.sidePadding,
            child: const Text('Nessun personaggio'),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: context.sidePadding.copyWith(top: 8, bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [for (final character in cast) _character(character)],
          ),
        );
      },
    );
  }

  Widget _character(AnimeCast character) {
    final texts = context.texts;
    return Pressable(
      onTap: () => openPage(
        context,
        ViewImage(url: character.animeCharImg, title: character.animeCharName),
      ),
      builder: (_, isFocused) => SizedBox(
        width: _width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FocusRing(
              isVisible: isFocused,
              radius: 12,
              child: CoverImage(
                url: character.animeCharImg,
                width: _width,
                height: _height,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              character.role,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texts.labelMedium!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            Text(character.animeCharName, style: texts.titleSmall),
          ],
        ),
      ),
    );
  }
}
