import 'package:miru_anime/backend/database/app_settings.dart';

enum Player {
  browser('Browser'),
  vlc('VLC'),
  infuse('Infuse');

  final String label;
  const Player(this.label);

  /// The address that opens [video] with this app.
  ///
  /// It isn't a [Uri] because it would turn `vlc://https://` into `vlc://https//`.
  String addressFor(String video) => switch (this) {
    browser => video,
    vlc => 'vlc://$video',
    infuse =>
      'infuse://x-callback-url/play?x-success=miruanime://'
          '&url=${Uri.encodeComponent(video)}',
  };
}

class CustomPlayer {
  static var player = Player.browser;

  static Future<void> getSetting() async {
    player = await AppSettings.readEnum(
      AppSettings.playerSetting,
      Player.values,
    );
  }

  static Future<void> saveSetting(Player value) {
    player = value;
    return AppSettings.saveInt(AppSettings.playerSetting, value.index);
  }
}
