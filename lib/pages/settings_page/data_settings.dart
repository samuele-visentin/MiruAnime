import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/database/app_data.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

/// Removes what the app keeps on the device.
class DataSettings extends StatelessWidget {
  final AppData data;

  /// Called after everything has been removed.
  final VoidCallback onReset;
  const DataSettings({
    super.key,
    this.data = const AppData(),
    required this.onReset,
  });

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
    } catch (_) {
      await _show('Operazione non riuscita. Riprova.');
      return;
    }
    await _show(done);
  }

  static Future<void> _show(String message) =>
      Fluttertoast.showToast(msg: message, toastLength: Toast.LENGTH_LONG);

  void _confirmReset(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: 'Rimuovere tutto?',
      closeLabel: 'Annulla',
      autofocusClose: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              child: Text(
                'Da questo dispositivo vengono eliminati:\n'
                '• la tua lista di anime\n'
                '• gli episodi visti e il punto in cui li hai lasciati\n'
                '• l\'accesso ad AniList e MyAnimeList\n'
                '• le opzioni, tema compreso\n'
                '• le immagini e i dati temporanei\n\n'
                'Non si può annullare. Le tue liste sui siti di AniList e '
                'MyAnimeList non cambiano.',
                style: context.texts.bodyMedium,
              ),
            ),
            DialogOption(
              label: 'Sì, rimuovi tutto',
              icon: Icons.delete_forever_rounded,
              onTap: () {
                Navigator.of(dialogContext).pop();
                _run(() async {
                  await data.clearAll();
                  onReset();
                }, 'Tutti i dati sono stati rimossi');
              },
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dati sul dispositivo', style: texts.titleLarge),
        Text(
          'La cache comprende le immagini e gli ultimi episodi visti degli '
          'anime che non sono nella tua lista.',
          style: texts.bodySmall!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(
              label: 'Cancella cache temporanea',
              icon: Icons.cleaning_services_outlined,
              onTap: () => _run(data.clearTemporary, 'Cache cancellata'),
            ),
            AppButton(
              label: 'Rimuovi tutto',
              icon: Icons.delete_forever_outlined,
              onTap: () => _confirmReset(context),
            ),
          ],
        ),
      ],
    );
  }
}
