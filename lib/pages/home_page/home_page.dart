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
import 'package:miru_anime/pages/home_page/tv_home_content.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/refresh_indicator.dart';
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
                child: HomeContent(page: page, ongoing: ongoing),
              );
      },
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final formFactor = FormFactor.of(context);
    final padding = context.pagePadding;
    return Skeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(padding.left, padding.top, 0, 0),
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 20),
            child: SkeletonBox(height: 240, radius: 20),
          ),
          for (var row = 0; row < 3; row++) ...[
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 180, height: 20, radius: 6),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: formFactor.posterWidth * 1.42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 10,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, _) =>
                    SkeletonBox(width: formFactor.posterWidth, height: 0),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
