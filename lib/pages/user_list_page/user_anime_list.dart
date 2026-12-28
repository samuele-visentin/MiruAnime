import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:miru_anime/backend/database/anime_library.dart';
import 'package:miru_anime/pages/specific_page/specific_anime.dart';
import 'package:miru_anime/pages/user_list_page/sort_filter.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/dropdown_alert.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/gallery/thumbnail_anime.dart';
import 'package:miru_anime/widgets/title_close_button.dart';

import '../../backend/database/anime_saved.dart';
import '../../utils/transition.dart';

class UserAnimeListPage extends StatefulWidget {
  static const route = '/userlist';
  const UserAnimeListPage({super.key});

  @override
  State<UserAnimeListPage> createState() => _UserAnimeListPageState();
}

class _UserAnimeListPageState extends State<UserAnimeListPage> {
  /// Kept while the app is open.
  static var _sort = SortType.recent;

  late final Stream<List<AnimeDatabase>> _anime = AnimeLibrary().watchAll();

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      route: UserAnimeListPage.route,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const Padding(padding: EdgeInsets.symmetric(vertical: 2)),
            Stack(
              alignment: Alignment.center,
              children: [
                const TitleWithCloseButton(text: 'La mia lista'),
                Positioned(
                  right: 25,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => DropdownAlert(
                          label: 'Ordine',
                          options: SortType.values,
                          labelOf: (sort) => sort.label,
                          selected: {_sort},
                          singleChoice: true,
                          onChanged: (selected) =>
                              setState(() => _sort = selected.single),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: FaIcon(
                        FontAwesomeIcons.sort,
                        size: 19,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                )
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(vertical: 4)),
            TabBar(
              indicatorColor: Theme.of(context).colorScheme.onPrimary,
              labelColor: Theme.of(context).colorScheme.onSurface,
              labelStyle: Theme.of(context).textTheme.bodyLarge!.copyWith(
                fontSize: 12
              ),
              tabs: const [
                Tab(text: 'In corso',),
                Tab(text: 'Finiti')
              ],
            ),
            Expanded(
              child: StreamBuilder(
                stream: _anime,
                builder: (_, snap) {
                  final anime = _sort.sort(snap.data ?? const []);
                  return TabBarView(
                    children: [
                      _GridViewAnime(
                        list: anime.where((e) => !e.userFinishedToWatch).toList(),
                        key: const PageStorageKey('listOngoing'),
                      ),
                      _GridViewAnime(
                        list: anime.where((e) => e.userFinishedToWatch).toList(),
                        key: const PageStorageKey('listFinished'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      )
    );
  }
}

class _GridViewAnime extends StatelessWidget {
  final List<AnimeDatabase> list;
  const _GridViewAnime({super.key, required this.list});

  @override
  Widget build(BuildContext context) {
    if(list.isEmpty) return Center(child: Text('Nessun anime', style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center,),);
    return CupertinoScrollbar(
      child: GridView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
        itemCount: list.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 150/230,
            mainAxisSpacing: 20, crossAxisSpacing: 15
        ),
        itemBuilder: (_,index) {
          final anime = list[index];
          return Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.onSurface),
              borderRadius: BorderRadius.circular(9)
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_,_,_)=> SpecificAnimePage(url: anime.animeUrl),
                  transitionsBuilder: transitionBuilder
                )
              ),
              onLongPress: () => Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_,_,_) => ViewImage(url: anime.imgUrl),
                  transitionsBuilder: transitionBuilder
                )
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ThumbnailAnime(
                    image: anime.imgUrl,
                    width: double.infinity,
                    height: 165,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 5),
                    child: Text(
                      anime.title,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurface
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    child: Text(
                      'Ep: ${anime.currentEpisode}',
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        fontSize: 9,
                        color: Theme.of(context).colorScheme.onSurface
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

