import 'package:flutter/services.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/globals/video_url.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// Opens [video] with [player].
///
/// Throws a [VideoUrlException], with a message for the user, if it can't.
Future<void> openWithPlayer(DirectUrlVideo video, Player player) async {
  final uri = Uri.tryParse(video.urlVideo);
  if (uri == null || !uri.hasScheme) {
    throw const VideoUrlException('Errore nell\'ottenimento del link');
  }
  var launched = false;
  try {
    launched = await launchUrlString(
      player.addressFor(video.urlVideo),
      mode: LaunchMode.externalApplication,
      webViewConfiguration: WebViewConfiguration(headers: video.headers),
    );
  } on PlatformException {
    // There is no app that can open the link.
  }
  if (!launched) {
    throw VideoUrlException(
      player == Player.browser
          ? 'Errore nell\'apertura del browser'
          : 'Errore nell\'apertura di ${player.label} '
                '(verifica di averlo installato)',
    );
  }
}
