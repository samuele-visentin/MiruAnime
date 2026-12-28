import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/app_colors.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/database/anime_saved.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/updater/app_updater.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/gallery/thumbnail_title_anime.dart';
import 'package:miru_anime/widgets/gallery/thumbnail_with_badge.dart';
import 'package:miru_anime/widgets/gallery/thumbnail_with_bottom_badge.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';
import 'package:miru_anime/widgets/shimmer_box.dart';
import 'package:miru_anime/widgets/updater_app.dart';
import 'package:shimmer/shimmer.dart';

class HomePage extends StatefulWidget {
  static const route = '/';
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _rankings = ['Today', 'Week', 'Month'];

  final _pageController = PageController();
  final _scrollController = ScrollController();
  final Stream<List<AnimeDatabase>> _userAnime = AnimeLibrary().watchOngoing();
  AnimeWorldHomePage? _page;
  Object? _error;
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _checkNewVersions();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkNewVersions() async {
    if (!await AppUpdater().checkNewVersions() || !mounted) return;
    if (Platform.isIOS) {
      showCupertinoDialog(
        context: context,
        builder: UpdaterWidget.iosAlertDialog,
      );
    } else {
      showDialog(context: context, builder: UpdaterWidget.androidAlertDialog);
    }
  }

  /// The current page, if any, is shown until the new one arrives.
  Future<void> _load() async {
    try {
      final page = await AnimeWorldScraper().getHomePage();
      if (!mounted) return;
      setState(() {
        _page = page;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (_page != null) {
        Fluttertoast.showToast(msg: 'Aggiornamento non riuscito');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      route: HomePage.route,
      scrollController: _scrollController,
      paddingTop: false,
      child: AppRefreshIndicator(
        onRefresh: _load,
        child: switch ((_page, _error)) {
          (final page?, _) => _successfulWidget(page),
          (null, final error?) => SafeArea(
            bottom: false,
            child: DefaultErrorPage(error: error.toString()),
          ),
          _ => const _ShimmerWidget(),
        },
      ),
    );
  }

  Widget _successfulWidget(AnimeWorldHomePage data) {
    return Stack(
      children: [
        SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top)),
              if (data.topAnime.isNotEmpty) ...[
                const _CustomTitle(title: 'Top Anime'),
                _selectTop(data.topAnime.length),
                _topAnime(data.topAnime),
              ],
              if (data.sliders.isNotEmpty) ...[
                const _CustomTitle(title: 'Raccomandati'),
                _Swiper(list: data.sliders),
              ],
              _userList(),
              _Section(title: 'In tendenza', list: data.trending),
              _Section(title: 'In corso', list: data.ongoing),
              _Section(title: 'Ultimi episodi', list: data.all),
              _Section(title: 'Sub ITA', list: data.subITA),
              _Section(title: 'Doppiati ITA', list: data.dubbed),
              _Section(title: 'Nuove aggiunte', list: data.newAdded),
              _Section(title: data.upcomingTitle, list: data.upcoming),
              const Padding(padding: EdgeInsets.symmetric(vertical: 5)),
            ],
          ),
        ),
        //Status bar gradient color
        Positioned(
          top: 0,
          child: Container(
            height: MediaQuery.of(context).padding.top,
            width: MediaQuery.of(context).size.width,
            decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.surface,
                    Theme.of(context).colorScheme.surface.withValues(alpha: 0.1),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                )
            ),
          ),
        ),
      ],
    );
  }

  Widget _userList() {
    return StreamBuilder(
      stream: _userAnime,
      builder: (_, snap) {
        final anime = snap.data ?? const [];
        if (anime.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CustomTitle(title: 'Continua a guardare'),
            _AnimeListViewWithBadge(
              list: anime.map(Anime.fromDatabase).toList(),
              prefixBadge: 'Ep: ',
            ),
          ],
        );
      },
    );
  }

  Widget _topAnime(List<List<Anime>> data) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 520),
      child: PageView(
        physics: const NeverScrollableScrollPhysics(),
        controller: _pageController,
        onPageChanged: (page) {
          setState(() => _activeTab = page);
        },
        children: [
          for (final (index, list) in data.indexed)
            _RankedAnime(list: list, key: PageStorageKey('top$index')),
        ],
      ),
    );
  }

  Widget _selectTop(int count) {
    Widget tab(String label, int tabNum){
      final bool isDisable = _activeTab != tabNum;
      return GestureDetector(
        onTap: () async => await _pageController.animateToPage(
          tabNum,
          duration: const Duration(milliseconds: 500),
          curve: Curves.fastOutSlowIn,
        ),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: !isDisable ? BoxDecoration(
              border: Border.all(
                  color: Theme.of(context).colorScheme.secondary,
                width: 2
              ),
              borderRadius: BorderRadius.circular(50)
          ) : const BoxDecoration(),
          child: Text(
            label,
            style: TextStyle(
              color: isDisable
                  ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65)
                  : Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
              fontSize: 16,
              fontFamily: 'Montserrat',
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (index, label) in _rankings.take(count).indexed)
            tab(label, index),
        ],
      ),
    );
  }
}

/// The recommended anime, one at a time and starting over after the last one.
class _Swiper extends StatefulWidget {
  final List<Anime> list;
  const _Swiper({required this.list});

  @override
  State<_Swiper> createState() => _SwiperState();
}

class _SwiperState extends State<_Swiper> {
  static const _scale = 0.7;

  /// Far enough from the start to be able to go back from the first anime.
  late final _controller = PageController(
    initialPage: _isSingle ? 0 : widget.list.length * 1000,
  );

  bool get _isSingle => widget.list.length == 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: PageView.builder(
        controller: _controller,
        itemCount: _isSingle ? 1 : null,
        itemBuilder: (_, page) {
          final anime = widget.list[page % widget.list.length];
          return AnimatedBuilder(
            animation: _controller,
            builder: (_, child) {
              final current = _controller.position.haveDimensions
                  ? _controller.page!
                  : _controller.initialPage;
              final distance = (current - page).abs().clamp(0, 1);
              return Transform.scale(
                scale: 1 - distance * (1 - _scale),
                child: child,
              );
            },
            child: ThumbnailWithTitle(
              title: anime.title,
              image: anime.thumbnail,
              urlAnime: anime.link,
              width: 340,
              height: 140,
            ),
          );
        },
      ),
    );
  }
}

class _RankedAnime extends StatelessWidget {
  final List<Anime> list;
  const _RankedAnime({super.key, required this.list});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ThumbnailWithBadge(
          title: list.first.title,
          thumbnail: list.first.thumbnail,
          link: list.first.link,
          width: MediaQuery.of(context).size.width * 0.85,
          height: 210,
          rank: list.first.rank ?? '1',
        ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10)),
        ConstrainedBox(
            constraints: const BoxConstraints(
                maxHeight: 245
            ),
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(left: 6),
              scrollDirection: Axis.horizontal,
              itemCount: list.length - 1,
              itemBuilder: (_, index) {
                final anime = list[index+1];
                return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.5),
                    child: ThumbnailWithBadge(
                      rank: anime.rank ?? '${index + 2}',
                      thumbnail: anime.thumbnail,
                      link: anime.link,
                      title: anime.title,
                    )
                );
              },
            )
        ),
      ],
    );
  }
}



/// A titled list of anime, hidden if the site doesn't have it.
class _Section extends StatelessWidget {
  final String title;
  final List<Anime> list;
  const _Section({required this.title, required this.list});

  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CustomTitle(title: title),
        _AnimeListView(list: list),
      ],
    );
  }
}

class _AnimeListView extends StatelessWidget {
  final List<Anime> list;
  const _AnimeListView({required this.list});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
          maxHeight: 245
      ),
      child: ListView.builder(
        padding: const EdgeInsets.only(left: 6),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (_, index) {
          final anime = list[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.5),
            child: ThumbnailWithTitle(
              title: anime.title,
              image: anime.thumbnail,
              urlAnime: anime.link,
            ),
          );
        },
      ),
    );
  }
}

class _AnimeListViewWithBadge extends StatelessWidget {
  final String prefixBadge;
  final List<Anime> list;
  const _AnimeListViewWithBadge({required this.list, this.prefixBadge = ''});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
          maxHeight: 245
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 6),
        physics: const BouncingScrollPhysics(),
        itemCount: list.length,
        itemBuilder: (_, index) {
          final anime = list[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.5),
            child: ThumbnailBottomBadge(
              title: anime.title,
              thumbnail: anime.thumbnail,
              link: anime.link,
              badge: '$prefixBadge${anime.info ?? '-'}',
            ),
          );
        },
      ),
    );
  }
}

class _CustomTitle extends StatelessWidget {
  final String title;
  const _CustomTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 18, bottom: 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.headlineLarge!.copyWith(color: Theme.of(context).colorScheme.secondary)
      ),
    );
  }
}

class _ShimmerWidget extends StatelessWidget {
  const _ShimmerWidget();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        children: [
          _title(),
          Shimmer.fromColors(
              baseColor: AppColors.baseColor,
              highlightColor: AppColors.highlightColor,
              child: Center(
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.85,
                  height: 210,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: AppColors.grey
                  ),
                ),
              )),
          const Padding(padding: EdgeInsets.symmetric(vertical: 5)),
          _row(),
          _title(),
          _row(),
          _title(),
          _row()
        ],
      ),
    );
  }

  Widget _row() {
    return ConstrainedBox(
      constraints: const BoxConstraints(
          maxHeight: 260
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        itemBuilder: (_,_){
          return const ShimmerBox(
              height: 225,
              width: 155
          );
        },
      ),
    );
  }
  Widget _title() {
    return const Padding(
      padding: EdgeInsets.only(left: 8.0,top: 10, bottom: 10),
      child: ShimmerBox(
        width: 200,
        height: 20,
      ),
    );
  }
}




