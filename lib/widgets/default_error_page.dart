import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/widgets/app_button.dart';

/// Explains to the user why a page can't be shown.
class DefaultErrorPage extends StatelessWidget {
  final String error;
  final VoidCallback? onRetry;
  const DefaultErrorPage({super.key, required this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final colors = context.colors;
    final muted = texts.bodyMedium!.copyWith(color: colors.onSurfaceVariant);
    return ListView(
      padding: context.pagePadding,
      children: [
        Text('Si è verificato un errore', style: texts.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Controlla se il tuo dispositivo è connesso a internet.',
          style: muted,
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Riprova',
              icon: Icons.refresh_rounded,
              style: AppButtonStyle.light,
              autofocus: FormFactor.of(context).isTv,
              onTap: onRetry,
            ),
          ),
        ],
        const SizedBox(height: 28),
        Text(
          'Se continua a non funzionare, il sito '
          '(${AnimeWorldEndPoints.hostname}) potrebbe non essere raggiungibile '
          'o essere cambiato. Nel primo caso riprova più tardi, nel secondo '
          'apri una issue su GitHub con questo messaggio:',
          style: muted,
        ),
        const SizedBox(height: 12),
        SelectableText(
          error,
          style: texts.bodySmall!.copyWith(color: colors.error),
        ),
      ],
    );
  }
}
