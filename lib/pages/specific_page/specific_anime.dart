import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/database/custom_player.dart';
import 'package:miru_anime/backend/models/anime_cast.dart';
import 'package:miru_anime/backend/models/comment.dart';
import 'package:miru_anime/backend/models/server.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/sites/anilist/anilist.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/sites/progress_sync.dart';
import 'package:miru_anime/backend/globals/external_player.dart';
import 'package:miru_anime/backend/globals/server_types.dart';
import 'package:miru_anime/pages/specific_page/macro_widget/comment_widget.dart';
import 'package:miru_anime/pages/specific_page/macro_widget/detail_anime.dart';
import 'package:miru_anime/pages/specific_page/macro_widget/related_content.dart';
import 'package:miru_anime/pages/specific_page/shimmer_page.dart';
import 'package:miru_anime/pages/video_player/video_player.dart';
import 'package:miru_anime/utils/transition.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/gallery/thumbnail_anime.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';
import 'package:share_plus/share_plus.dart';

class SpecificAnimePage extends StatefulWidget {
  static const randomAnimeRoute = '/random';
  static const route = '/specific';
  final String? url;
  final bool isRandom;
  const SpecificAnimePage({super.key, this.url, this.isRandom = false});

  @override
  State<SpecificAnimePage> createState() => _SpecificAnimePageState();
}

class _SpecificAnimePageState extends State<SpecificAnimePage> {
  static const _sync = ProgressSync();

  final _library = AnimeLibrary();
  late Future<AnimeWorldSpecificAnime> _anime = _load();

  /// Null until the address of the random anime is known.
  late String? _url = widget.url;
  StreamSubscription<AnimeDatabase?>? _savedSubscription;
  bool _isAdded = false;
  int _currentServer = 0;
  ServerName _nameServer = ServerName.none;
  final _comments = <String, Future<List<UserComment>>>{};
  Future<List<AnimeCast>>? _cast;

  Future<AnimeWorldSpecificAnime> _load() async {
    final scraper = AnimeWorldScraper();
    final url = _url ??= await scraper.getRandomAnime();
    final anime = await scraper.getSpecificAnimePage(url);
    if (!mounted) return anime;

    _currentServer = 0;
    _nameServer = anime.servers.firstOrNull?.name ?? ServerName.none;
    await _savedSubscription?.cancel();
    if (!mounted) return anime;
    _savedSubscription = _library.watch(anime.animeID).listen((saved) {
      setState(() => _isAdded = saved != null);
    });
    return anime;
  }

  @override
  void dispose() {
    _savedSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      route: SpecificAnimePage.route,
      child: FutureBuilder<AnimeWorldSpecificAnime?>(
        future: _anime,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const ShimmerAnimePage();
          } else if (snap.hasError) {
            return AppRefreshIndicator(
                triggerMode: RefreshIndicatorTriggerMode.anywhere,
                onRefresh: () async => setState(() => _anime = _load()),
                child: DefaultErrorPage(error: snap.error.toString()));
          }
          return _successfulPage(snap.data!);
        },
      ),
    );
  }

  Widget _successfulPage(AnimeWorldSpecificAnime data) {
    final buttonColor = Theme.of(context).colorScheme.secondary;

    final thumbnailWithBadge = Padding(
      padding: const EdgeInsets.only(top: 4, left: 25),
      child: Stack(
        alignment: Alignment.topLeft,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(PageRouteBuilder(
                pageBuilder: (_, _, _) => ViewImage(url: data.image), transitionsBuilder: transitionBuilder)),
            child: ThumbnailAnime(
              width: 145,
              height: 200,
              image: data.image,
            ),
          ),
          _Badge(voto: data.info.voto),
        ],
      ),
    );

    final addRemoveButton = IconButton(
        iconSize: 20,
        splashRadius: 20,
        onPressed: () => _manageStorage(data),
        icon: FaIcon(
          _isAdded ? FontAwesomeIcons.circleMinus : FontAwesomeIcons.circlePlus,
          color: buttonColor,
          //size: 17,
        ));

    final shareButton = IconButton(
      splashRadius: 20,
      iconSize: 20,
      icon: FaIcon(
        FontAwesomeIcons.share,
        color: buttonColor,
        //size: 17,
      ),
      onPressed: () {
        SharePlus.instance.share(ShareParams(text: _url));
      },
    );

    final closeButton = GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: SizedBox(
        width: 36,
        height: 20,
        child: FaIcon(
          FontAwesomeIcons.circleXmark,
          size: 20,
          color: buttonColor,
        ),
      ),
    );

    final title = Padding(
      padding: const EdgeInsets.only(top: 10.0, left: 8.0, right: 8.0),
      child: Center(
        child: SizedBox(
          height: 150,
          child: Text(
            data.title,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
            maxLines: 7,
          ),
        ),
      ),
    );

    final section = Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        GestureDetector(
            onTap: () {
              final cast = _loadCast(data);
              Navigator.of(context).push(PageRouteBuilder(
                  pageBuilder: (_, _, _) => DetailWidget(
                        description: data.description,
                        detail: data.info,
                        nextEpisode: data.nextEpisode,
                        cast: cast,
                      ),
                  transitionsBuilder: transitionBuilder));
            },
            child: Text(
              'Dettagli',
              style: Theme.of(context).textTheme.bodyMedium,
            )),
        GestureDetector(
            onTap: () {
              final comments = _loadComments('animeComment', data);
              Navigator.of(context).push(PageRouteBuilder(
                  pageBuilder: (_, _, _) => CommentWidget(comments: comments, name: 'Commenti'),
                  transitionsBuilder: transitionBuilder));
            },
            child: Text(
              'Commenti',
              style: Theme.of(context).textTheme.bodyMedium,
            )),
        GestureDetector(
            onTap: () {
              Navigator.of(context).push(PageRouteBuilder(
                  pageBuilder: (_, _, _) => RelatedContent(simili: data.simili, correlati: data.correlati),
                  transitionsBuilder: transitionBuilder));
            },
            child: Text(
              'Altri contenuti',
              style: Theme.of(context).textTheme.bodyMedium,
            )),
      ],
    );

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            thumbnailWithBadge,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        addRemoveButton,
                        shareButton,
                        closeButton,
                      ],
                    ),
                    title
                  ],
                ),
              ),
            )
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
        ),
        section,
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 5.0),
        ),
        const Divider(
          indent: 8,
          endIndent: 8,
          thickness: 1.5,
          height: 0,
          color: AppColors.grey,
        ),
        Expanded(
          child: _episodeWidget(data),
        )
      ],
    );
  }

  Widget _episodeWidget(AnimeWorldSpecificAnime anime) {
    final List<AnimeWorldServer> data = anime.servers;
    final buttonColor = Theme.of(context).colorScheme.secondary;

    Widget selectServer() {
      final leftArrow = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_currentServer > 0) {
            setState(() {
              --_currentServer;
              _nameServer = data[_currentServer].name;
            });
          }
        },
        child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FaIcon(
              FontAwesomeIcons.backward,
              size: 20,
              color: _currentServer > 0 ? buttonColor : AppColors.grey.withValues(alpha: 0.35),
            )),
      );

      final serverName = SizedBox(
        width: 175,
        child: Text(_nameServer.toString(), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
      );

      final rightArrow = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (_currentServer < data.length - 1) {
            setState(() {
              ++_currentServer;
              _nameServer = data[_currentServer].name;
            });
          }
        },
        child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FaIcon(
              FontAwesomeIcons.forward,
              size: 20,
              color: _currentServer < data.length - 1 ? buttonColor : AppColors.grey.withValues(alpha: 0.35),
            )),
      );

      return Row(
        textBaseline: TextBaseline.ideographic,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [leftArrow, serverName, rightArrow],
      );
    }

    if (data.isEmpty) {
      return Center(
        child: Text(
          'Non ci sono episodi',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 1.5),
            child: CupertinoScrollbar(
              child: ListView.builder(
                key: const PageStorageKey('EpsiodeWidget'),
                itemBuilder: (context, index) {
                  final episode = data[_currentServer].listEpisode[index];
                  final title = SizedBox(
                    width: 125,
                    height: 20,
                    child: Center(
                      child: Text('Episodio: ${episode.title}', style: Theme.of(context).textTheme.bodyMedium),
                    ),
                  );

                  final playButton = Visibility(
                    visible: _nameServer != ServerName.youtube,
                    replacement: const SizedBox(
                      width: 27,
                    ),
                    child: SizedBox(
                      width: 27,
                      height: 20,
                      child: IconButton(
                        iconSize: 20,
                        splashRadius: 20,
                        padding: EdgeInsets.zero,
                        onPressed: () => _playEpisode(episode, anime),
                        icon: FaIcon(
                          FontAwesomeIcons.play,
                          color: buttonColor,
                          //size: 17,
                        ),
                      ),
                    ),
                  );

                  final playBrowser = SizedBox(
                    width: 27,
                    height: 20,
                    child: IconButton(
                      iconSize: 20,
                      splashRadius: 20,
                      padding: EdgeInsets.zero,
                      onPressed: () => _playBrowserVideo(episode, anime),
                      icon: FaIcon(
                        FontAwesomeIcons.compass,
                        color: buttonColor,
                      ),
                    ),
                  );

                  final openComment = SizedBox(
                    width: 27,
                    height: 20,
                    child: IconButton(
                      iconSize: 20,
                      splashRadius: 20,
                      padding: EdgeInsets.zero,
                      onPressed: () => _openComment(anime, episode),
                      icon: FaIcon(
                        FontAwesomeIcons.solidComment,
                        color: buttonColor,
                        //size: 17,
                      ),
                    ),
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0, top: 12.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            textBaseline: TextBaseline.ideographic,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              const SizedBox(
                                width: 40,
                              ),
                              playButton,
                              const SizedBox(
                                width: 20,
                              ),
                              playBrowser,
                              const SizedBox(
                                width: 20,
                              ),
                              openComment,
                            ],
                          ),
                        )
                      ],
                    ),
                  );
                },
                itemCount: data[_currentServer].listEpisode.length,
              ),
            ),
          ),
        ),
        Divider(
          indent: 20,
          endIndent: 20,
          height: 0,
          thickness: 1,
          color: Theme.of(context).colorScheme.secondary.withAlpha(80),
        ),
        selectServer(),
      ],
    );
  }

  /// The comments already loaded are reused, but a failed request is repeated.
  Future<List<UserComment>> _loadComments(
    String key,
    AnimeWorldSpecificAnime anime, [
    AnimeWorldEpisode? episode,
  ]) => _comments[key] ??= AnimeWorldScraper()
      .getComment(anime.comment, episode?.commentID ?? '', episode?.referer)
      .onError((Object error, stackTrace) {
        _comments.remove(key);
        Error.throwWithStackTrace(error, stackTrace);
      });

  Future<List<AnimeCast>> _loadCast(AnimeWorldSpecificAnime anime) =>
      _cast ??= Anilist().getCastAnime(anime.anilistLink).onError((
        Object error,
        stackTrace,
      ) {
        _cast = null;
        Error.throwWithStackTrace(error, stackTrace);
      });

  void _openComment(AnimeWorldSpecificAnime anime, AnimeWorldEpisode episode) {
    final comments = _loadComments(episode.title, anime, episode);
    Navigator.of(context).push(PageRouteBuilder(
        pageBuilder: (_, _, _) => CommentWidget(comments: comments, name: anime.title),
        transitionsBuilder: transitionBuilder));
  }

  void _playEpisode(AnimeWorldEpisode episode, AnimeWorldSpecificAnime anime) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => AppVideoPlayer(
          episode: episode,
          nameServer: _nameServer,
          animeName: anime.title,
        ),
        transitionsBuilder: transitionBuilder,
      ),
    );
    _markWatched(episode, anime);
  }

  Future<void> _playBrowserVideo(AnimeWorldEpisode episode, AnimeWorldSpecificAnime anime) async {
    try {
      final video = await AnimeWorldScraper().getUrlVideo(episode, _nameServer);
      await openWithPlayer(video, CustomPlayer.player);
    } catch (e) {
      Fluttertoast.showToast(msg: 'Errore: $e', toastLength: Toast.LENGTH_LONG);
      return;
    }
    _markWatched(episode, anime);
  }

  void _markWatched(AnimeWorldEpisode episode, AnimeWorldSpecificAnime anime) {
    _library.markWatched(anime, episode, url: _url!);
    _reportFailures(_sync.watched(anime, episode));
  }

  void _manageStorage(AnimeWorldSpecificAnime anime) {
    if (_isAdded) {
      _library.remove(anime.animeID);
      _reportFailures(_sync.paused(anime));
    } else {
      _library.add(anime, url: _url!);
      _reportFailures(_sync.planned(anime));
    }
  }

  Future<void> _reportFailures(Future<List<String>> update) async {
    final sites = await update;
    if (sites.isEmpty) return;
    Fluttertoast.showToast(
      msg: 'Aggiornamento non riuscito su ${sites.join(' e ')}',
      toastLength: Toast.LENGTH_LONG,
    );
  }
}

class _Badge extends StatelessWidget {
  final String voto;
  const _Badge({required this.voto});

  @override
  Widget build(BuildContext context) {
    final rating = voto != 'N/A' ? voto.split('/')[0] : '-';
    return Container(
      height: 30,
      width: 50,
      decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            AppColors.darkBlue,
            AppColors.darkPurple,
            AppColors.purple,
          ], stops: [
            0.15,
            0.65,
            1
          ], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.only(bottomRight: Radius.circular(8))),
      child: Center(
          child: Text(
        rating,
        style: Theme.of(context)
            .textTheme
            .titleSmall!
            .copyWith(color: AppColors.white, fontSize: 12, fontWeight: FontWeight.w800),
        textAlign: TextAlign.center,
      )),
    );
  }
}
