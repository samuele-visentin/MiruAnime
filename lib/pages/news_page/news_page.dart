import 'package:material_ui/material_ui.dart';
import 'package:miru_anime/app_theme/theme.dart';
import 'package:miru_anime/backend/models/news.dart';
import 'package:miru_anime/backend/sites/animeworld/endpoints.dart';
import 'package:miru_anime/backend/sites/animeworld/scraper.dart';
import 'package:miru_anime/layout/form_factor.dart';
import 'package:miru_anime/logic/paged_list.dart';
import 'package:miru_anime/utils/navigation.dart';
import 'package:miru_anime/widgets/app_scaffold.dart';
import 'package:miru_anime/widgets/cover_image.dart';
import 'package:miru_anime/widgets/gallery/fullscreen_image.dart';
import 'package:miru_anime/widgets/paged_list_view.dart';
import 'package:miru_anime/widgets/pressable.dart';
import 'package:miru_anime/widgets/skeleton.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final _controller = ScrollController();
  final _news = PagedList<News>((page) async {
    final data = await AnimeWorldScraper().getNewsWithPage(
      '${AnimeWorldEndPoints.news}$page',
    );
    return (items: data.news, maxPage: data.maxPage);
  });

  @override
  void initState() {
    super.initState();
    _news.refresh();
  }

  @override
  void dispose() {
    _news.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'News',
    builder: (context) => PagedListView(
      list: _news,
      controller: _controller,
      loading: const ListSkeleton(itemHeight: 150),
      builder: (news) => ListView.separated(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: context.pagePadding,
        itemCount: news.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => _NewsCard(
          news[index],
          autofocus: index == 0 && FormFactor.of(context).isTv,
        ),
      ),
    ),
  );
}

class _NewsCard extends StatelessWidget {
  static const _radius = 16.0;

  final News news;
  final bool autofocus;
  const _NewsCard(this.news, {required this.autofocus});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Pressable.outlined(
      onTap: () => launchUrl(Uri.parse(news.url)),
      onLongPress: () => openPage(context, ViewImage(url: news.img)),
      autofocus: autofocus,
      radius: _radius,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            CoverImage(url: news.img, width: 110, height: 130, radius: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    news.time,
                    style: texts.labelMedium!.copyWith(color: colors.secondary),
                  ),
                  Text(
                    news.title,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: texts.titleMedium,
                  ),
                  Text(
                    news.body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall!.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
