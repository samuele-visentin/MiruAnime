import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/updater/app_updater.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/web_link.dart';

/// Tells the user that there is a new version of the app.
class UpdaterDialog extends StatelessWidget {
  const UpdaterDialog({super.key});

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Nuova versione disponibile!',
    message:
        'Scarica la nuova versione da GitHub e installala senza cancellare la '
        'versione corrente',
    options: [
      DialogOption(
        label: 'Apri GitHub',
        icon: Icons.open_in_new_rounded,
        autofocus: true,
        onTap: () {
          // The package is downloaded by the browser of the system.
          openWebLink(AppUpdater.releasesUrl, inBrowser: true);
          Navigator.of(context).pop();
        },
      ),
    ],
  );
}
