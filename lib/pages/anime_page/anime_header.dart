import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/pages/anime_page/episode_actions.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:share_plus/share_plus.dart';

/// The poster of an anime, that opens in full screen.
class AnimePoster extends StatelessWidget {
  final String url;
  final double width;

  /// Called if the image can't be loaded.
  final VoidCallback? onError;
  const AnimePoster({
    super.key,
    required this.url,
    required this.width,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    final image = CoverImage(
      url: url,
      width: width,
      height: width * 1.42,
      radius: 14,
      onError: onError,
    );
    // On television it would only be in the way of the buttons.
    if (FormFactor.of(context).isTv) return image;
    return Pressable.outlined(
      onTap: () => openPage(context, ViewImage(url: url)),
      semanticLabel: 'Apri la copertina',
      radius: 14,
      child: image,
    );
  }
}

/// The title of an anime at the top of its page, in the middle of its space.
class AnimeTitle extends StatelessWidget {
  final String title;
  const AnimeTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    title,
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: context.texts.headlineSmall,
  );
}

/// The score, the number of episodes and the state of an anime.
class AnimeSummary extends StatelessWidget {
  final DetailAnime info;
  final TextAlign textAlign;
  const AnimeSummary(this.info, {super.key, this.textAlign = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    final style = context.texts.bodySmall!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final score = info.voto.split('/').first.trim();
    final hasScore = double.tryParse(score.replaceAll(',', '.')) != null;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (hasScore) ...[
            TextSpan(
              text: score,
              style: style.copyWith(
                color: context.colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const TextSpan(text: ' su 10, '),
          ],
          TextSpan(text: '${info.numberEpisode} episodi\n${info.status.name}'),
        ],
      ),
      textAlign: textAlign,
    );
  }
}

/// The main action of the page: going on from the last episode opened.
class ResumeButton extends StatelessWidget {
  final AnimeDetails details;
  const ResumeButton(this.details, {super.key});

  @override
  Widget build(BuildContext context) {
    final episode = details.nextToWatch;
    if (episode == null) {
      return const AppButton(label: 'Nessun episodio', onTap: null);
    }
    return AppButton(
      label:
          '${details.isResuming ? 'Riprendi' : 'Guarda'} '
          'episodio ${episode.title}',
      icon: Icons.play_arrow_rounded,
      style: AppButtonStyle.primary,
      autofocus: FormFactor.of(context).isTv,
      onTap: () => details.open(context, episode),
    );
  }
}

/// The main button of the page, with the list next to it.
class PlayActions extends StatelessWidget {
  final AnimeDetails details;
  const PlayActions(this.details, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(child: ResumeButton(details)),
      SaveButton(details, isCompact: true),
    ],
  );
}

/// Adds the anime to the list of the user, or removes it.
class SaveButton extends StatelessWidget {
  final AnimeDetails details;

  /// Whether it is only an icon.
  final bool isCompact;
  const SaveButton(this.details, {super.key, this.isCompact = false});

  @override
  Widget build(BuildContext context) {
    final icon = details.isSaved
        ? Icons.bookmark_rounded
        : Icons.bookmark_border_rounded;
    return isCompact
        ? AppIconButton(
            icon: icon,
            label: details.isSaved
                ? 'Rimuovi dalla mia lista'
                : 'Aggiungi alla mia lista',
            color: context.colors.secondary,
            onTap: details.toggleSaved,
          )
        : AppButton(
            icon: icon,
            label: details.isSaved ? 'Nella mia lista' : 'Aggiungi alla lista',
            onTap: details.toggleSaved,
          );
  }
}

class ShareButton extends StatelessWidget {
  final AnimeDetails details;
  final AppIconButtonStyle style;
  const ShareButton(
    this.details, {
    super.key,
    this.style = AppIconButtonStyle.surface,
  });

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: Icons.ios_share_rounded,
    label: 'Condividi',
    style: style,
    onTap: () => SharePlus.instance.share(
      ShareParams(
        text: details.url,
        // iPads show the options next to the button.
        sharePositionOrigin: _positionOf(context),
      ),
    ),
  );

  static Rect? _positionOf(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
  }
}
