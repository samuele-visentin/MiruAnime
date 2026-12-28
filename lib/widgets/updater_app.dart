import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/updater/app_updater.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/web_link.dart';

/// Tells the user that there is a new version of the app.
abstract final class UpdaterWidget {
  static const _title = 'Nuova versione disponibile!';
  static const _message =
      'Scarica la nuova versione da GitHub e installala senza cancellare la '
      'versione corrente';

  static void _openGitHub(BuildContext context) {
    // The package is downloaded by the browser of the system.
    openWebLink(AppUpdater.releasesUrl, inBrowser: true);
    Navigator.of(context).pop();
  }

  static Widget androidAlertDialog(BuildContext context) => AppDialog(
    title: _title,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Text(_message),
          ),
          DialogOption(
            label: 'Apri GitHub',
            icon: Icons.open_in_new_rounded,
            autofocus: true,
            onTap: () => _openGitHub(context),
          ),
        ],
      ),
    ),
  );

  static Widget iosAlertDialog(BuildContext context) => CupertinoAlertDialog(
    title: const Text(_title),
    content: const Text(_message),
    actions: [
      CupertinoDialogAction(
        child: const Text('Più tardi'),
        onPressed: () => Navigator.of(context).pop(),
      ),
      CupertinoDialogAction(
        isDefaultAction: true,
        child: const Text('Apri GitHub'),
        onPressed: () => _openGitHub(context),
      ),
    ],
  );
}
