import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/backend/globals/video_parser/doodstream_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/streamlare_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/streamtape_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/userload_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/vup_parser.dart';
import 'package:miru_anime/backend/globals/video_parser/vvvvid.dart';
import 'package:miru_anime/backend/globals/video_url.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/backend/models/news.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/models/title_variants.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/models/upcoming_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/anime_section.dart';
import 'package:miru_anime/backend/sites/animeworld/client.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/parser.dart';

/// Gets the contents of AnimeWorld.
///
/// The pages are parsed in another isolate, so that the UI doesn't drop frames.
class AnimeWorldScraper {
  final AnimeWorldClient _client;

  AnimeWorldScraper({AnimeWorldClient? client})
    : _client = client ?? AnimeWorldClient.shared;

  Future<AnimeWorldHomePage> getHomePage() =>
      _load(AnimeWorldEndPoints.sitePrefixS, parseHomePage);

  Future<List<Anime>> getSearchList(String title) =>
      _load(AnimeWorldEndPoints.search(title), parseSearch);

  /// The versions of the anime with the given [ids], subbed and dubbed.
  Future<List<CatalogueAnime>> findAnime(
    List<String> titles,
    MediaIds ids,
  ) async {
    final found = <String, CatalogueAnime>{};
    Future<void> search(String title) async {
      for (final anime in await searchCatalogue(title)) {
        if (anime.ids.matches(ids)) found[anime.animeID] = anime;
      }
    }

    // The site gives only the first results, and the dubbed ones have this name.
    for (final title in titles) {
      await search(title);
      await search('$title (ITA)');
    }
    if (found.isEmpty) {
      // The seasons are often written in another way, and so is the end of the title.
      for (final title in TitleVariants.of(titles)) {
        await search(title);
        if (found.isNotEmpty) break;
      }
    }
    return found.values.toList();
  }

  /// What the site has with names like [titles], to suggest it if the right anime isn't
  /// there.
  Future<List<Anime>> findSimilar(List<String> titles) async {
    final found = <String, Anime>{};
    final variants = TitleVariants.of(titles);
    for (final title in variants.isEmpty ? titles.take(1) : variants.take(3)) {
      for (final anime in await getSearchList(title)) {
        found[anime.link] ??= anime;
      }
    }
    if (found.isEmpty) {
      final words = TitleVariants.short(titles.firstOrNull ?? '').split(' ');
      if (words.length > 2) {
        for (final anime in await getSearchList(words.take(2).join(' '))) {
          found[anime.link] ??= anime;
        }
      }
    }
    return found.values.take(_maxSimilar).toList();
  }

  static const _maxSimilar = 12;

  /// The first results for [title], with their IDs on the other sites.
  Future<List<CatalogueAnime>> searchCatalogue(String title) async {
    try {
      return await _searchCatalogue(title);
    } catch (_) {
      // The token expires with the cookies of the site.
      _client.forgetCsrfToken();
      return _searchCatalogue(title);
    }
  }

  Future<List<CatalogueAnime>> _searchCatalogue(String title) async {
    final json = await _client.postJson(
      AnimeWorldEndPoints.apiSearch + Uri.encodeQueryComponent(title),
      headers: {
        'CSRF-Token': await _client.csrfToken(),
        'X-Requested-With': 'XMLHttpRequest',
        'Referer': AnimeWorldEndPoints.sitePrefixS,
      },
    );
    return parseCatalogue(json);
  }

  /// A page of a list of anime, with the number of the last page.
  Future<AnimeGenericData> getGenericPageInfo(String url) =>
      _load(url, parseAnimeList);

  /// A page of the news, with the number of the last page.
  Future<NewsData> getNewsWithPage(String url) => _load(url, parseNews);

  Future<List<Href>> getUpcomingSections() =>
      _load(AnimeWorldEndPoints.upcoming, parseUpcomingSections);

  /// The anime announced at [url]. With [filteredUrl], only those that are also in
  /// that list, whose address is ready for the page number.
  Future<UpComingAnime> getUpcomingAnime(
    String url, {
    String? filteredUrl,
  }) async {
    final (anime, links) = await (
      _load(url, parseUpcomingAnime),
      filteredUrl == null ? Future.value(null) : _getAllLinks(filteredUrl),
    ).wait;
    return links == null
        ? anime
        : anime.where((anime) => links.contains(anime.link));
  }

  /// The links of the anime in all the pages of a list.
  Future<Set<String>> _getAllLinks(String url) async {
    final first = await getGenericPageInfo('${url}1');
    final others = await Future.wait([
      for (var page = 2; page <= first.maxPage; page++)
        getGenericPageInfo('$url$page'),
    ]);
    return {
      for (final page in [first, ...others])
        for (final anime in page.list) anime.link,
    };
  }

  /// The address of a random anime.
  Future<String> getRandomAnime() =>
      _client.getRedirect(AnimeWorldEndPoints.random);

  Future<AnimeWorldSpecificAnime> getSpecificAnimePage(String url) async {
    final response = await _client.getPage(
      url,
      headers: {
        HttpHeaders.refererHeader: AnimeWorldEndPoints.sitePrefixS,
        HttpHeaders.upgradeHeader: '?1',
        'DNT': '1',
      },
    );
    return compute(_parseAnimePage, (response.data ?? '', response.realUri));
  }

  /// The comments of an anime, or of one of its episodes if [episodeID] is
  /// given.
  Future<List<UserComment>> getComment(
    AnimeWorldComment info, [
    String episodeID = '',
    String? referer,
  ]) async {
    final body = await _client.post(
      '${AnimeWorldEndPoints.apiComment}${info.commentId}/$episodeID',
      headers: {
        'CSRF-Token': info.token,
        'Referer': referer ?? info.referer,
        'X-Requested-With': 'XMLHttpRequest',
        'Origin': AnimeWorldEndPoints.sitePrefixNoS,
        'Sec-Fetch-Dest': 'empty',
        'Sec-Fetch-Mode': 'cors',
        'Sec-Fetch-Site': 'same-origin',
        'Sec-GPC': '1',
        'TE': 'trailers',
        'Accept': 'text/html, */*; q=0.01',
      },
    );
    return compute(parseComments, body);
  }

  Future<DirectUrlVideo> getUrlVideo(
    AnimeWorldEpisode episode,
    ServerName server,
  ) async {
    final json = await _client.getJson(
      AnimeWorldEndPoints.apiEpisode + episode.dataID,
      headers: {
        'X-Requested-With': 'XMLHttpRequest',
        'Referer': episode.referer,
      },
    );
    final grabber = json['grabber'];
    if (grabber is! String || grabber.isEmpty) {
      throw VideoUrlException('$server: il sito non ha fornito il video');
    }
    return switch (server) {
      ServerName.youtube ||
      ServerName.animeworld => DirectUrlVideo(grabber, const {}),
      ServerName.server2 => DirectUrlVideo(
        matchOrThrow(RegExp('link=(.+)'), grabber, '$server').group(1)!,
        const {},
      ),
      ServerName.vvvvid => VvvvidServer().urlVideo(grabber),
      ServerName.streamtape => StreamtapeParser().getUrl(
        grabber,
        episode.referer,
      ),
      ServerName.doodStream => DoodstreamParser().getUrl(grabber),
      ServerName.userload => UserloadParser().getUrl(grabber),
      ServerName.streamlare => StreamlareParser().getUrlVideo(grabber),
      ServerName.vup => VupParser().getUrlVideo(grabber),
      ServerName.none => throw const VideoUrlException('Server non supportato'),
    };
  }

  Future<T> _load<T>(String url, T Function(String body) parse) async {
    final response = await _client.getPage(url);
    return compute(parse, response.data ?? '');
  }
}

AnimeWorldSpecificAnime _parseAnimePage((String, Uri) page) =>
    parseAnimePage(page.$1, page.$2);
