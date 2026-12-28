import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/backend/models/anime.dart';
import 'package:miru_anime/backend/models/home_page.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/backend/updater/app_updater.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/pages/home_page/home_content.dart';
import 'package:miru_anime/pages/home_page/featured_anime.dart';
import 'package:miru_anime/pages/home_page/tv_home_content.dart';
import 'package:miru_anime/widgets/app_button.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';
import 'package:miru_anime/widgets/scroll_edge.dart';
import 'package:miru_anime/widgets/skeleton.dart';
import 'package:miru_anime/widgets/updater_app.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The others are in the list of the user.
  static const _maxOngoing = 20;

  final Stream<List<Anime>> _ongoing = AnimeLibrary().watchOngoing().map(
    (saved) => saved.take(_maxOngoing).map(Anime.fromDatabase).toList(),
  );
  AnimeWorldHomePage? _page;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _checkNewVersions();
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

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    if (page == null) {
      return _error == null
          ? const _HomeSkeleton()
          : DefaultErrorPage(error: '$_error', onRetry: _retry);
    }
    return StreamBuilder(
      stream: _ongoing,
      builder: (context, snapshot) {
        final ongoing = snapshot.data ?? const <Anime>[];
        return FormFactor.of(context).isTv
            ? TvHomeContent(page: page, ongoing: ongoing)
            : AppRefreshIndicator(
                onRefresh: _load,
                child: StatusBarEdge(
                  // The image at the top can stay under the status bar.
                  threshold: 120,
                  child: HomeContent(page: page, ongoing: ongoing),
                ),
              );
      },
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return Skeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          // The title and the button of the recommended anime.
          Container(
            height: FormFactor.of(context).isTv
                ? TvHomeContent.headerHeight
                : FeaturedAnime.heightOf(context),
            padding: padding.copyWith(bottom: 10),
            alignment: Alignment.bottomLeft,
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBox(width: 220, height: 64),
                SkeletonBox(width: 62, height: AppButton.height, radius: 16),
              ],
            ),
          ),
          for (var row = 0; row < 3; row++) const AnimeRowSkeleton(),
        ],
      ),
    );
  }
}
