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
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/default_error_page.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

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

  /// Goes back if the user doesn't choose any.
  Future<CatalogueAnime?> _chooseVersion(List<CatalogueAnime> versions) async {
    final version = await showAppDialog<CatalogueAnime>(
      context: context,
      builder: (context) => AppDialog(
        title: widget.listed!.title,
        closeLabel: 'Annulla',
        options: [
          for (final (index, version) in versions.indexed)
            DialogOption(
              label: version.title,
              icon: Icons.play_arrow_rounded,
              autofocus: index == 0,
              onTap: () => Navigator.of(context).pop(version),
            ),
        ],
      ),
    );
    if (version == null && mounted) Navigator.of(context).pop();
    return version;
  }

  @override
  void dispose() {
    _details.dispose();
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
