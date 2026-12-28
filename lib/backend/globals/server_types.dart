/// The video servers supported by the app.
enum ServerName {
  animeworld('AnimeWorld Server', '9'),
  vvvvid('VVVVID', '3'),
  streamtape('Streamtape', '8'),
  server2('Server 2', '6'),
  doodStream('DoodStream', '2'),
  userload('Userload', '17'),
  youtube('YouTube', '4'),
  streamlare('Streamlare', '25'),
  vup('VUP', '18'),
  none('', '');

  final String label;

  /// Identifier of the server in the pages of AnimeWorld.
  final String siteId;

  const ServerName(this.label, this.siteId);

  /// The server with the given [siteId], or [none] if it isn't supported.
  static ServerName fromSiteId(String? siteId) => values.firstWhere(
    (server) => server.siteId == siteId,
    orElse: () => none,
  );

  @override
  String toString() => label;
}
