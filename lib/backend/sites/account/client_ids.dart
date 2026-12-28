/// The IDs of the app on the sites with an account. They are public: the sites show
/// them in the address of the login page. A client secret must never be here.
///
/// The build warns about the empty ones, because the app can't log in there.
abstract final class ClientIds {
  /// From https://anilist.co/settings/developer
  static const anilist = '';

  /// From https://myanimelist.net/apiconfig, with "other" as the app type.
  static const myAnimeList = '';
}
