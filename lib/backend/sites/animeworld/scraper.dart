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

  /// A page of a list of anime, with the number of the last page.
  Future<AnimeGenericData> getGenericPageInfo(String url) =>
      _load(url, parseAnimeList);

  /// A page of the news, with the number of the last page.
  Future<NewsData> getNewsWithPage(String url) => _load(url, parseNews);

  Future<List<Href>> getUpcomingSections() =>
      _load(AnimeWorldEndPoints.upcoming, parseUpcomingSections);

  Future<UpComingAnime> getUpcomingAnime(String url) =>
      _load(url, parseUpcomingAnime);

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
