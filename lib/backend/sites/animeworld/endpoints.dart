class AnimeWorldEndPoints {
  static const endfix = 'ac';
  static const hostname = 'www.animeworld.$endfix';
  static const sitePrefixNoS = 'https://$hostname';
  static const sitePrefixS = '$sitePrefixNoS/';
  static const searchPageUrl = '${sitePrefixS}search?keyword=';
  static const apiSearch = '${sitePrefixS}api/search/v2?keyword=';
  static const apiComment = '${sitePrefixS}api/comments/anime/get/';
  static const apiEpisode = '${sitePrefixS}api/episode/info?id=';
  static const newest = '${sitePrefixS}newest?page=';
  static const last = '${sitePrefixS}updated?page=';
  static const ongoing = '${sitePrefixS}ongoing?page=';
  static const random = '${sitePrefixS}random';
  static const anime = '${sitePrefixS}animes?page=';
  static const movies = '${sitePrefixS}movies?page=';
  static const ova = '${sitePrefixS}ova?page=';
  static const ona = '${sitePrefixS}ona?page=';
  static const special = '${sitePrefixS}specials?page=';
  static const music = '${sitePrefixS}music?page=';
  static const advanceSearch = '${sitePrefixS}filter?';
  static const news = '${sitePrefixS}news?page=';
  static const upcoming = '${sitePrefixS}upcoming/';

  static final _siteUri = Uri.parse(sitePrefixS);
  static final _siteHost = RegExp(r'^(www\.)?animeworld\.\w+$');

  /// The search page for [title], which can contain any character.
  static String search(String title) =>
      searchPageUrl + Uri.encodeQueryComponent(title);

  /// Makes a link found in a page absolute.
  static String resolve(String href) => _siteUri.resolve(href).toString();

  /// The address of a list, ready for the page number to be appended.
  static String paged(String href) {
    final url = resolve(href);
    return '$url${url.contains('?') ? '&' : '?'}page=';
  }

  /// Points [url] to the current domain of the site, which changes from time to
  /// time: the links in the user's list may have been saved with an old one.
  static Uri currentUri(String url) {
    final uri = _siteUri.resolve(url);
    return _siteHost.hasMatch(uri.host)
        ? uri.replace(scheme: 'https', host: hostname)
        : uri;
  }
}
