import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/backend/models/tracked_anime.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/logic/listed_anime.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';

/// Looks for an anime of an online list on AnimeWorld, and gives the one to open.
///
/// The user only has to choose if there are more versions of it.
class FindAnimeDialog extends StatefulWidget {
  final ListedAnime anime;
  const FindAnimeDialog(this.anime, {super.key});

  static Future<CatalogueAnime?> show(
    BuildContext context,
    ListedAnime anime,
  ) => showAppDialog(context: context, builder: (_) => FindAnimeDialog(anime));

  @override
  State<FindAnimeDialog> createState() => _FindAnimeDialogState();
}

class _FindAnimeDialogState extends State<FindAnimeDialog> {
  List<CatalogueAnime>? _found;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    final anime = widget.anime;
    try {
      final found = await AnimeWorldScraper().findAnime(
        anime.titles,
        anime.ids,
      );
      if (!mounted) return;
      if (found.length == 1) return Navigator.of(context).pop(found.single);
      setState(() => _found = found);
    } catch (_) {
      if (mounted) setState(() => _hasFailed = true);
    }
  }

  void _retry() {
    setState(() => _hasFailed = false);
    _search();
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: widget.anime.title,
    closeLabel: 'Annulla',
    isLoading: !_hasFailed && _found == null,
    message: switch (_found) {
      _ when _hasFailed => 'AnimeWorld non risponde. Controlla la connessione.',
      [] =>
        'Questo anime non è su AnimeWorld, quindi non si può guardare '
            'dall\'app.',
      _ => null,
    },
    options: [
      if (_hasFailed)
        DialogOption(
          label: 'Riprova',
          icon: Icons.refresh_rounded,
          autofocus: true,
          onTap: _retry,
        )
      else
        for (final (index, version) in (_found ?? const []).indexed)
          DialogOption(
            label: version.title,
            icon: Icons.play_arrow_rounded,
            autofocus: index == 0,
            onTap: () => Navigator.of(context).pop(version),
          ),
    ],
  );
}
