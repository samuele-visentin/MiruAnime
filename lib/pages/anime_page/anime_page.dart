import 'dart:async';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/specific_page.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/anime_details.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/navigation/side_bar.dart';
import 'package:miru_anime/pages/anime_page/anime_skeleton.dart';
import 'package:miru_anime/pages/anime_page/layouts/phone_layout.dart';
import 'package:miru_anime/pages/anime_page/layouts/tablet_layout.dart';
import 'package:miru_anime/pages/anime_page/layouts/tv_layout.dart';
import 'package:miru_anime/pages/anime_page/not_found_view.dart';
import 'package:miru_anime/pages/anime_page/server_button.dart';
import 'package:miru_anime/pages/anime_page/versions_view.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';

/// Everything about an anime: its episodes, the details and the comments.
class AnimePage extends StatefulWidget {
  /// Null for a random anime, or for the one of [listed].
  final String? url;

  /// An anime of an online list, that is searched while the page loads.
  final ListedAnime? listed;

  /// The poster to show instead of the one of the site.
  final String? cover;

  const AnimePage({super.key, required String this.url, this.cover})
    : listed = null;
  const AnimePage.random({super.key}) : url = null, listed = null, cover = null;
  const AnimePage.listed(ListedAnime this.listed, {super.key})
    : url = null,
      cover = null;

  @override
  State<AnimePage> createState() => _AnimePageState();
}

class _AnimePageState extends State<AnimePage> {
  late final _details = AnimeDetails(
    url: widget.url,
    listed: widget.listed,
    cover: widget.cover,
    chooseVersion: _chooseVersion,
    onSyncFailed: (sites) => Fluttertoast.showToast(
      msg: 'Aggiornamento non riuscito su ${sites.join(' e ')}',
      toastLength: Toast.LENGTH_LONG,
    ),
  );

  @override
  void initState() {
    super.initState();
    _details.load();
  }

  /// What the user is choosing from, and where the answer goes.
  ({List<CatalogueAnime> versions, Completer<CatalogueAnime?> answer})? _choice;

  /// Shows the versions in place of the page. Null if the user goes back.
  Future<CatalogueAnime?> _chooseVersion(List<CatalogueAnime> versions) {
    if (!mounted) return Future.value();
    final answer = Completer<CatalogueAnime?>();
    setState(() => _choice = (versions: versions, answer: answer));
    return answer.future;
  }

  void _onChosen(CatalogueAnime version) {
    final answer = _choice?.answer;
    setState(() => _choice = null);
    answer?.complete(version);
  }

  @override
  void dispose() {
    _details.dispose();
    _choice?.answer.complete(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WithSideBar(
        child: ListenableBuilder(
          listenable: _details,
          builder: (context, _) {
            final anime = _details.anime;
            return anime == null
                ? _unloaded()
                : AnimeContent(details: _details, anime: anime);
          },
        ),
      ),
    );
  }

  /// The user can go back also while the page loads.
  Widget _unloaded() => switch (_details.error) {
    null when _choice != null => VersionsView(
      anime: widget.listed!,
      versions: _choice!.versions,
      onChosen: _onChosen,
    ),
    null => const AnimePageSkeleton(),
    AnimeNotFoundException(:final similar) => NotFoundView(
      anime: widget.listed!,
      similar: similar,
      onRetry: _details.load,
    ),
    final error => PageLayout(
      title: '',
      showsBack: true,
      builder: (_) => DefaultErrorPage(error: '$error', onRetry: _details.load),
    ),
  };
}

/// The page of [anime], in the layout for the screen.
class AnimeContent extends StatelessWidget {
  final AnimeDetails details;
  final AnimeWorldSpecificAnime anime;
  const AnimeContent({super.key, required this.details, required this.anime});

  @override
  Widget build(BuildContext context) => WithServerButton(
    details: details,
    child: switch (FormFactor.of(context)) {
      FormFactor.phone => PhoneAnimeLayout(details: details, anime: anime),
      FormFactor.tablet => TabletAnimeLayout(details: details, anime: anime),
      FormFactor.tv => TvAnimeLayout(details: details, anime: anime),
    },
  );
}
